import Foundation
import MultiplayerAPI
#if !os(macOS)
import Security
#endif

final class ClientIDProvider {
    enum ProviderError: Error {
        case unexpectedData
    }

    let clientID: ClientID

    init(
        service: String = "com.tundraclans.huntergatherers.clientid",
        account: String = "default"
    ) {
        self.clientID = (try? Self.loadOrCreate(service: service, account: account)) ?? ClientID(UUID().uuidString)
    }

    private static func loadOrCreate(service: String, account: String) throws -> ClientID {
#if os(macOS)
        // The macOS app is ad-hoc signed during development, so a keychain item's signature-bound
        // ACL prompts for the login-keychain password on every rebuild. The client ID is a
        // non-sensitive random peer identifier, so persist it in UserDefaults instead — no prompt.
        let key = "\(service).\(account)"
        if let existing = UserDefaults.standard.string(forKey: key), !existing.isEmpty {
            return ClientID(existing)
        }
        let newID = ClientID(UUID().uuidString)
        UserDefaults.standard.set(newID.rawValue, forKey: key)
        return newID
#else
        if let existing = try load(service: service, account: account) {
            return existing
        }

        let newID = ClientID(UUID().uuidString)
        try store(newID, service: service, account: account)
        return newID
#endif
    }

#if !os(macOS)
    private static func load(service: String, account: String) throws -> ClientID? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { return nil }
        guard let data = item as? Data else { throw ProviderError.unexpectedData }
        guard let string = String(data: data, encoding: .utf8) else { throw ProviderError.unexpectedData }
        return ClientID(string)
    }

    private static func store(_ clientID: ClientID, service: String, account: String) throws {
        let data = Data(clientID.rawValue.utf8)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        if status == errSecDuplicateItem {
            // Another thread/process beat us; that's fine.
            return
        }
        guard status == errSecSuccess else { return }
    }
#endif
}
