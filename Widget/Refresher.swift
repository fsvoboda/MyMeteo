import CoreLocation
import Foundation
import MeteoCore

/// Récupère toutes les données du widget (position, météo, vigilance) en une passe.
/// Chaque morceau échoue indépendamment ; on retombe alors sur le dernier état connu.
enum Refresher {
    static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral   // pas de cache disque
        c.timeoutIntervalForRequest = 10
        c.timeoutIntervalForResource = 15
        return URLSession(configuration: c)
    }()

    static func fetch(_ url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    static func weather(latitude: Double, longitude: Double) async -> WeatherSnapshot? {
        guard let data = try? await fetch(OpenMeteo.url(latitude: latitude, longitude: longitude)) else { return nil }
        return try? OpenMeteo.parse(data)
    }

    static func vigilance() async -> VigilanceStatus {
        do {
            let data = try await fetch(Meteoalarm.franceURL)
            if let v = try Meteoalarm.strongest(from: data) { return .active(v) }
            return .none  // flux lu, aucune alerte du jour
        } catch {
            return .unknown
        }
    }

    /// Nom de commune et région depuis les coordonnées.
    static func place(for location: CLLocation) async -> (commune: String?, region: String?) {
        let geocoder = CLGeocoder()
        let placemarks = try? await geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "fr_FR"))
        let p = placemarks?.first
        return (p?.locality, p?.administrativeArea)
    }

    @MainActor
    static func refresh() async -> MeteoEntry {
        let previous = SnapshotStore.load()
        let fetcher = LocationFetcher()
        let location = await fetcher.currentLocation()

        // Pas de position : dernier état connu, sinon message court.
        guard let location else {
            if let previous {
                return MeteoEntry(date: .now, snapshot: previous, message: fetcher.isAuthorized ? "Position indisponible" : "Position non autorisée", isStale: true)
            }
            return MeteoEntry(date: .now, snapshot: nil,
                              message: fetcher.isAuthorized ? "Position indisponible" : "Ouvrez l’app pour autoriser la position", isStale: false)
        }

        let lat = location.coordinate.latitude
        let lon = location.coordinate.longitude
        let (commune, area) = await place(for: location)
        let regionCity = Regions.city(forAdministrativeArea: area)

        async let localW = weather(latitude: lat, longitude: lon)
        async let regionalW: WeatherSnapshot? = {
            guard let r = regionCity else { return nil }
            return await weather(latitude: r.latitude, longitude: r.longitude)
        }()
        async let vigi = vigilance()
        let (l, rw, v) = await (localW, regionalW, vigi)

        let regional: RegionalWeather? = {
            guard let r = regionCity, let rw else { return nil }
            return RegionalWeather(cityName: r.city, regionName: r.region, weather: rw)
        }()

        // Si le géocodage échoue, on garde le dernier nom connu quand on est resté au même endroit.
        let nearPrevious = previous.map {
            CLLocation(latitude: $0.latitude, longitude: $0.longitude).distance(from: location) < 10_000
        } ?? false
        let name = commune ?? (nearPrevious ? previous?.commune : nil) ?? "Position actuelle"

        let fresh = WidgetSnapshot(commune: name, latitude: lat, longitude: lon, local: l,
                                   regional: regional, vigilance: v, updatedAt: .now)
        // On ne complète avec l'ancien état que ce qui reste valable à cet endroit.
        var usable = previous
        if !nearPrevious { usable?.local = nil }
        if usable?.regional?.regionName != regionCity?.region { usable?.regional = nil }
        let (merged, stale) = fresh.filled(from: usable)
        SnapshotStore.save(merged)
        return MeteoEntry(date: .now, snapshot: merged, message: nil, isStale: stale)
    }
}
