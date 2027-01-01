import Foundation

/// Kho dùng chung giữa app HoangAnhCALL và Call Directory Extension (qua App Group).
enum SharedStore {

    static let appGroupID = "group.com.hoanganhcall.app"
    static let rulesKey = "ha_rules_v1"

    /// Bundle ID của extension chặn cuộc gọi.
    static let extensionBundleID = "com.hoanganhcall.app.CallBlocker"

    static var defaults: UserDefaults {
        return UserDefaults(suiteName: appGroupID) ?? UserDefaults.standard
    }

    static func loadRules() -> [PrefixEngine.Rule] {
        guard let data = defaults.data(forKey: rulesKey) else { return [] }
        return (try? JSONDecoder().decode([PrefixEngine.Rule].self, from: data)) ?? []
    }

    static func saveRules(_ rules: [PrefixEngine.Rule]) {
        guard let data = try? JSONEncoder().encode(rules) else { return }
        defaults.set(data, forKey: rulesKey)
        defaults.synchronize()
    }
}
