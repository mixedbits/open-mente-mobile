#if DEBUG && targetEnvironment(simulator)
import SwiftUI
import Security

private final class SimulatorTrust: NSObject, URLSessionTaskDelegate {
    let certificate: Data
    init(_ certificate: Data) { self.certificate = certificate }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let space = challenge.protectionSpace
        guard space.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              space.host == "127.0.0.1", space.port == 8787,
              let trust = space.serverTrust,
              let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate],
              let leaf = chain.first, SecCertificateCopyData(leaf) as Data == certificate,
              SecTrustSetAnchorCertificates(trust, [leaf] as CFArray) == errSecSuccess,
              SecTrustSetAnchorCertificatesOnly(trust, true) == errSecSuccess,
              SecTrustEvaluateWithError(trust, nil) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct LocalRelay: View {
    @Binding var preview: Lesson?
    @Binding var library: Data?
    @State private var status = "Checking relay…"
    @State private var pairing = false
    @State private var attempt = 0

    var body: some View {
        Button { attempt += 1 } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.clockwise")
                Text(status)
            }.font(.footnote.weight(.medium)).foregroundStyle(Theme.link).frame(minHeight: 44)
        }
        .disabled(pairing)
        .accessibilityHint("Check local relay again. Desktop pairing is separate.")
        .task(id: attempt) {
            status = "Checking relay…"
            #if LOCAL_CHANNEL
            let dir = URL.cachesDirectory.path
            let modeURL = URL.cachesDirectory.appending(path: "simulator.mode")
            let mode = (try? String(contentsOf: modeURL, encoding: .utf8)) ?? "once"
            let scan = FileManager.default.fileExists(atPath: dir + "/simulator.pipe")
            if scan || mode == "return" {
                pairing = true
                defer { pairing = false }
                status = mode == "return" ? "Reconnecting to desktop…" : "Pairing with local desktop…"
                let bytes = await Task.detached { () -> Data? in
                    let capacity = 1024 * 1024
                    var buffer = [UInt8](repeating: 0, count: capacity)
                    if mode == "remember" {
                        guard scan, (try? "return".write(to: modeURL, atomically: true, encoding: .utf8)) != nil else { return nil }
                    }
                    guard var seed = try? SimulatorIdentity.seed(mode) else { return nil }
                    defer { _ = seed.withUnsafeMutableBytes { $0.initializeMemory(as: UInt8.self, repeating: 0) } }
                    let count = seed.withUnsafeBufferPointer { om_simulator_snapshot(dir, &buffer, capacity, $0.baseAddress, $0.count) }
                    return count > 0 ? Data(buffer.prefix(count)) : nil
                }.value
                if !Task.isCancelled {
                    if let bytes, let object = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
                       object["version"] as? Int == 1, let rows = object["lessons"] as? [Any], !rows.isEmpty {
                        library = bytes
                        return
                    }
                    let lesson = bytes.flatMap { try? JSONDecoder().decode(Lesson.self, from: $0) }
                    preview = lesson
                    let source = try? String(contentsOf: URL.cachesDirectory.appending(path: "simulator.source"), encoding: .utf8)
                    status = lesson == nil ? "Desktop unavailable · Retry or pair again" :
                        (source == "desktop" ? "Desktop review card" : "Sample lesson · Local relay")
                }
                return
            }
            #endif
            let result = await Self.check()
            if !Task.isCancelled { status = result }
        }
    }

    static func check() async -> String {
        let file = URL.cachesDirectory.appending(path: "simulator.der")
        guard let der = try? Data(contentsOf: file) else { return "Local relay not configured" }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 4
        config.connectionProxyDictionary = [:]
        let session = URLSession(configuration: config, delegate: SimulatorTrust(der), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        do {
            let (_, response) = try await session.data(from: URL(string: "https://127.0.0.1:8787/ready")!)
            if let http = response as? HTTPURLResponse, http.statusCode == 204,
               http.value(forHTTPHeaderField: "X-MenteRelay") == "v1" {
                return "Local relay reachable"
            }
        } catch {}
        return "Local relay unavailable"
    }
}
#endif
