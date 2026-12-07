import Foundation
import MeteoCore

/// Dernier état connu du widget « MyMéteo Thème » (clé séparée de celle du widget principal).
enum ThemeStore {
    private static let key = "dernierEtatTheme"

    static func load() -> ThemeSnapshot? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(ThemeSnapshot.self, from: data)
    }

    static func save(_ snapshot: ThemeSnapshot) {
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
