#if DEBUG && targetEnvironment(simulator) && LOCAL_CHANNEL
import Foundation
import Security

enum SimulatorIdentity {
    enum Failure: Error { case unavailable }

    static func seed(_ mode: String) throws -> [UInt8] {
        if mode == "once" { return [] }
        guard mode == "remember" || mode == "return" else { throw Failure.unavailable }
        // Keychain items can outlive an installation. A missing non-backed-up marker
        // must never automatically adopt the old installation's key.
        let marker = URL.applicationSupportDirectory.appending(path: "local-install")
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "io.mixedbits.openmente.local.v1",
            kSecAttrAccount as String: "simulator",
            kSecAttrSynchronizable as String: false
        ]
        if mode == "remember" {
            var data = Data(count: 64)
            guard data.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 64, $0.baseAddress!) }) == errSecSuccess else {
                throw Failure.unavailable
            }
            let attributes: [String: Any] = [
                kSecValueData as String: data,
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            ]
            var item = query
            item.merge(attributes) { _, new in new }
            let result = SecItemAdd(item as CFDictionary, nil)
            if result == errSecDuplicateItem {
                guard SecItemUpdate(query as CFDictionary, attributes as CFDictionary) == errSecSuccess else { throw Failure.unavailable }
            } else if result != errSecSuccess { throw Failure.unavailable }
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            try data.prefix(32).write(to: marker, options: .atomic)
            var url = marker
            var flags = URLResourceValues()
            flags.isExcludedFromBackup = true
            try url.setResourceValues(flags)
        }
        var request = query
        request[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data, data.count == 64,
              try Data(contentsOf: marker) == data.prefix(32) else { throw Failure.unavailable }
        return Array(data.suffix(32))
    }
}
#endif
