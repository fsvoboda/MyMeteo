import CoreLocation
import MeteoCore
import WidgetKit

struct ThemeEntry: TimelineEntry {
    let date: Date
    let snapshot: ThemeSnapshot?
    let isStale: Bool
}

struct ThemeProvider: TimelineProvider {
    func placeholder(in context: Context) -> ThemeEntry {
        let days = [
            DailyForecast(day: Presentation.isoDay(.now), maximum: 9, minimum: 3, weatherCode: 3),
            DailyForecast(day: Presentation.isoDay(.now.addingTimeInterval(86_400)), maximum: 7, minimum: -1, weatherCode: 61),
            DailyForecast(day: Presentation.isoDay(.now.addingTimeInterval(172_800)), maximum: 10, minimum: 4, weatherCode: 0),
        ]
        return ThemeEntry(date: .now, snapshot: ThemeSnapshot(commune: "Votre commune", latitude: 0, longitude: 0,
                                                              forecasts: days, updatedAt: .now), isStale: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (ThemeEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        Task { completion(await ThemeRefresher.refresh()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ThemeEntry>) -> Void) {
        Task {
            // Timeline légère : l'heure avance seule, il suffit de changer la date à minuit.
            let current = await ThemeRefresher.refresh()
            let now = Date.now
            let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86_400))
            let entries = [now, midnight].map {
                ThemeEntry(date: $0, snapshot: current.snapshot, isStale: current.isStale)
            }
            let reload = min(now.addingTimeInterval(20 * 60), midnight)
            completion(Timeline(entries: entries, policy: .after(reload)))
        }
    }
}

enum ThemeRefresher {
    @MainActor
    static func refresh() async -> ThemeEntry {
        let previous = ThemeStore.load()
        let fetcher = LocationFetcher()
        guard let location = await fetcher.currentLocation() else {
            return ThemeEntry(date: .now, snapshot: previous, isStale: previous != nil)
        }
        let lat = location.coordinate.latitude
        let lon = location.coordinate.longitude
        let (commune, _) = await Refresher.place(for: location)
        let forecasts: [DailyForecast]? = await {
            guard let data = try? await Refresher.fetch(OpenMeteo.dailyURL(latitude: lat, longitude: lon)) else { return nil }
            return try? OpenMeteo.parseDaily(data)
        }()

        let nearPrevious = previous.map {
            CLLocation(latitude: $0.latitude, longitude: $0.longitude).distance(from: location) < 10_000
        } ?? false
        let name = commune ?? (nearPrevious ? previous?.commune : nil) ?? "Position actuelle"

        // Réseau en échec : on garde les anciennes prévisions seulement si on est resté au même endroit.
        let kept = nearPrevious ? previous?.forecasts : nil
        let usable = forecasts ?? kept ?? []
        let snap = ThemeSnapshot(commune: name, latitude: lat, longitude: lon, forecasts: usable, updatedAt: .now)
        if forecasts != nil { ThemeStore.save(snap) }
        return ThemeEntry(date: .now, snapshot: snap, isStale: forecasts == nil)
    }
}
