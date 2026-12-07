import Foundation

/// Dernière position connue du widget « Lumière du jour » (préférences de l'extension, aucun App Group).
struct DaylightPlace: Codable {
    /// `nil` tant que la commune n'a pas pu être trouvée.
    var city: String?
    var latitude: Double
    var longitude: Double
}

enum DaylightStore {
    private static let key = "dernierePositionLumiere"

    static func load() -> DaylightPlace? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(DaylightPlace.self, from: data)
    }

    static func save(_ place: DaylightPlace) {
        if let data = try? JSONEncoder().encode(place) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
