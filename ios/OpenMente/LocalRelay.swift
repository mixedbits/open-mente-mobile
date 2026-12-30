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
    @State private var status = "Checking relay…"
    @State private var attempt = 0

    var body: some View {
        Button { attempt += 1 } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.clockwise")
                Text(status)
            }.font(.footnote.weight(.medium)).foregroundStyle(Theme.link).frame(minHeight: 44)
        }
        .accessibilityHint("Check local relay again. Desktop pairing is separate.")
        .task(id: attempt) {
            status = "Checking relay…"
            let result = await check()
            if !Task.isCancelled { status = result }
        }
    }

    private func check() async -> String {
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
