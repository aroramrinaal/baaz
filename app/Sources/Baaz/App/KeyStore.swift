// The Sarvam key the user pasted, kept in the macOS Keychain and nowhere else.

import Foundation
import Security

enum KeyStore {
    private static let place: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "dev.baaz.mac",
        kSecAttrAccount as String: "Sarvam API key",
    ]

    static func read() -> String? {
        var found: CFTypeRef?
        let query = place.merging([kSecReturnData as String: true]) { $1 }
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func write(_ key: String) -> Bool {
        let value: [String: Any] = [kSecValueData as String: Data(key.utf8)]
        let status = SecItemUpdate(place as CFDictionary, value as CFDictionary)
        guard status == errSecItemNotFound else { return status == errSecSuccess }
        return SecItemAdd(place.merging(value) { $1 } as CFDictionary, nil) == errSecSuccess
    }
}
