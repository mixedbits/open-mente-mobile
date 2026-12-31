#if DEBUG && USB_CHANNEL && !targetEnvironment(simulator)
import SwiftUI
import CryptoKit

struct WiredReader: View {
    @Environment(\.scenePhase) private var phase
    @State private var data: Data?
    @State private var status = "Connecting to your Mac…"

    @State private var ready = false
    @State private var session = WiredSession()

    @State private var start = ContinuousClock.now

    var body: some View {
        Group {
            if let data {
                Library(data: data) { ready = true }
                    .opacity(session.visible ? 1 : 0)
                    .allowsHitTesting(session.visible)
                    .accessibilityHidden(!session.visible)
                    .overlay { if !session.visible { ProgressView("Checking USB connection…") } }
            } else {
                VStack(spacing: 16) {
                    Image("Logo").resizable().frame(width: 52, height: 52)
                    Text("OpenMente").font(.title.bold())
                    Text(status).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                }.padding()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .opacity(phase == .active ? 1 : 0)
        .onChange(of: phase) { _, state in
            if state != .active { session.hide() }
        }
        // This task must outlive a blocked native probe and invalidate its result.
        .task(id: session.deadline) {
            guard let deadline = session.deadline else { return }
            do { try await ContinuousClock().sleep(until: start.advanced(by: deadline)) }
            catch { return }
            if !Task.isCancelled && session.expire(at: start.duration(to: .now)) { data = nil }
        }
        .task {
            guard let bytes = await Task.detached(operation: Self.receive).value,
                  !Task.isCancelled else {
                status = "Couldn’t load classes. Reconnect from your Mac."
                return
            }
            guard UIApplication.shared.applicationState == .active else {
                status = "Session ended. Reconnect from your Mac."
                return
            }
            data = bytes
            status = "Session ended. Reconnect from your Mac."
            // A live session requires the offline reader to actually mount.
            for _ in 0..<40 {
                if ready || data == nil || Task.isCancelled { break }
                try? await Task.sleep(for: .milliseconds(100))
            }
            guard ready else {
                data = nil
                status = "Reader unavailable. Reconnect from your Mac."
                return
            }
            let clock = ContinuousClock()
            while !Task.isCancelled && data != nil {
                if session.expired(at: start.duration(to: clock.now)) { break }
                if UIApplication.shared.applicationState != .active {
                    try? await Task.sleep(for: .milliseconds(150))
                    continue
                }
                let probe = session.generation
                let connected = await Task.detached { om_usb_active() }.value
                guard !Task.isCancelled, probe == session.generation,
                      UIApplication.shared.applicationState == .active else { continue }
                session.verify(probe, at: start.duration(to: clock.now), connected: connected)
                if !session.visible { break }
                try? await Task.sleep(for: .seconds(2))
            }
            session.hide()
            data = nil
        }
    }

    nonisolated private static func receive() -> Data? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "-wiredPreview"), args.count > index + 2,
              args[index + 1].wholeMatch(of: /[0-9a-f]{32}/) != nil,
              let cert = Data(base64Encoded: args[index + 2]), (1...4096).contains(cert.count) else { return nil }
        let file = URL.cachesDirectory.appending(path: args[index + 1])
        let key = Curve25519.Signing.PrivateKey()
        do { try key.publicKey.rawRepresentation.write(to: file, options: [.withoutOverwriting, .completeFileProtection]) }
        catch { return nil }
        defer { try? FileManager.default.removeItem(at: file) }
        var seed = key.rawRepresentation
        defer { seed.resetBytes(in: 0..<seed.count) }
        let capacity = 1024 * 1024
        var output = [UInt8](repeating: 0, count: capacity)
        let count = cert.withUnsafeBytes { pin in
            seed.withUnsafeBytes { privateKey in
                om_usb_snapshot(pin.bindMemory(to: UInt8.self).baseAddress, pin.count,
                                privateKey.bindMemory(to: UInt8.self).baseAddress, &output, capacity)
            }
        }
        let bytes = Data(output.prefix(count))
        guard let object = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any],
              object["version"] as? Int == 1, let rows = object["lessons"] as? [Any],
              !rows.isEmpty else { return nil }
        return bytes
    }
}
#endif
