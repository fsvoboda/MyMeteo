import Foundation

public struct RegionCity: Equatable, Sendable {
    public let region: String
    public let city: String
    public let latitude: Double
    public let longitude: Double
}

/// Région -> préfecture (ville principale) : 13 régions métropolitaines + outre-mer.
public enum Regions {
    public static let all: [RegionCity] = [
        .init(region: "Île-de-France", city: "Paris", latitude: 48.8566, longitude: 2.3522),
        .init(region: "Auvergne-Rhône-Alpes", city: "Lyon", latitude: 45.7640, longitude: 4.8357),
        .init(region: "Provence-Alpes-Côte d’Azur", city: "Marseille", latitude: 43.2965, longitude: 5.3698),
        .init(region: "Occitanie", city: "Toulouse", latitude: 43.6047, longitude: 1.4442),
        .init(region: "Nouvelle-Aquitaine", city: "Bordeaux", latitude: 44.8378, longitude: -0.5792),
        .init(region: "Hauts-de-France", city: "Lille", latitude: 50.6292, longitude: 3.0573),
        .init(region: "Grand Est", city: "Strasbourg", latitude: 48.5734, longitude: 7.7521),
        .init(region: "Bourgogne-Franche-Comté", city: "Dijon", latitude: 47.3220, longitude: 5.0415),
        .init(region: "Centre-Val de Loire", city: "Orléans", latitude: 47.9029, longitude: 1.9093),
        .init(region: "Pays de la Loire", city: "Nantes", latitude: 47.2184, longitude: -1.5536),
        .init(region: "Bretagne", city: "Rennes", latitude: 48.1173, longitude: -1.6778),
        .init(region: "Normandie", city: "Rouen", latitude: 49.4432, longitude: 1.0993),
        .init(region: "Corse", city: "Ajaccio", latitude: 41.9192, longitude: 8.7386),
        .init(region: "Guadeloupe", city: "Basse-Terre", latitude: 15.9985, longitude: -61.7260),
        .init(region: "Martinique", city: "Fort-de-France", latitude: 14.6161, longitude: -61.0588),
        .init(region: "Guyane", city: "Cayenne", latitude: 4.9224, longitude: -52.3135),
        .init(region: "La Réunion", city: "Saint-Denis", latitude: -20.8789, longitude: 55.4481),
        .init(region: "Mayotte", city: "Mamoudzou", latitude: -12.7806, longitude: 45.2279),
    ]

    /// Autres écritures renvoyées par le géocodeur (selon la langue / la version d'iOS).
    private static let aliases: [String: String] = [
        "french guiana": "guyane",
        "reunion": "la reunion",
        "corsica": "corse",
        "brittany": "bretagne",
        "normandy": "normandie",
        "provence alpes cote d azur": "provence alpes cote d azur",
        "paca": "provence alpes cote d azur",
    ]

    /// Ignore casse, accents, apostrophes (droite ou courbe) et tirets.
    static func normalize(_ s: String) -> String {
        let folded = s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "fr_FR"))
        let cleaned = folded.map { ch -> Character in
            "-'’‘`".contains(ch) ? " " : ch
        }
        let parts = String(cleaned).split(separator: " ").map(String.init)
        let joined = parts.joined(separator: " ")
        return aliases[joined] ?? joined
    }

    /// Trouve la ville principale à partir de `CLPlacemark.administrativeArea`.
    public static func city(forAdministrativeArea area: String?) -> RegionCity? {
        guard let area, !area.isEmpty else { return nil }
        let key = normalize(area)
        return all.first { normalize($0.region) == key }
    }
}
