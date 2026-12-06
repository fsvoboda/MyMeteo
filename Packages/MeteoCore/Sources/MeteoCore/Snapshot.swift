import Foundation

public struct RegionalWeather: Codable, Equatable, Sendable {
    public var cityName: String
    public var regionName: String
    public var weather: WeatherSnapshot

    public init(cityName: String, regionName: String, weather: WeatherSnapshot) {
        self.cityName = cityName
        self.regionName = regionName
        self.weather = weather
    }
}

/// Tout ce que le widget affiche ; sauvegardé tel quel comme « dernier état connu ».
public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public var commune: String
    public var latitude: Double
    public var longitude: Double
    public var local: WeatherSnapshot?
    public var regional: RegionalWeather?
    public var vigilance: VigilanceStatus
    public var updatedAt: Date

    public init(commune: String, latitude: Double, longitude: Double, local: WeatherSnapshot?,
                regional: RegionalWeather?, vigilance: VigilanceStatus, updatedAt: Date) {
        self.commune = commune
        self.latitude = latitude
        self.longitude = longitude
        self.local = local
        self.regional = regional
        self.vigilance = vigilance
        self.updatedAt = updatedAt
    }

    /// Complète les parties qui n'ont pas pu être rafraîchies (réseau) avec l'ancien état.
    /// Retourne aussi `true` si au moins une partie vient de l'ancien état (donnée « périmée »).
    public func filled(from previous: WidgetSnapshot?) -> (snapshot: WidgetSnapshot, isPartlyStale: Bool) {
        var s = self
        var stale = false
        if s.local == nil, let p = previous?.local { s.local = p; stale = true }
        if s.regional == nil, let p = previous?.regional { s.regional = p; stale = true }
        if s.vigilance == .unknown, let p = previous?.vigilance, p != .unknown { s.vigilance = p; stale = true }
        return (s, stale)
    }
}
