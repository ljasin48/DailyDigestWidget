import Foundation
import WidgetKit

enum DigestStore {
    static var defaults: UserDefaults {
        UserDefaults(suiteName: DigestConfig.appGroupID) ?? .standard
    }

    static func save(_ snapshot: DigestSnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(snapshot) {
            defaults.set(data, forKey: DigestConfig.cacheKey)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func load() -> DigestSnapshot? {
        guard let data = defaults.data(forKey: DigestConfig.cacheKey) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(DigestSnapshot.self, from: data)
    }
}
