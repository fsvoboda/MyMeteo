import MeteoCore
import WidgetKit

struct MeteoEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    /// Message court affiché quand il manque une donnée essentielle.
    let message: String?
    /// Vrai si une partie vient du dernier état connu.
    let isStale: Bool
}

struct MeteoProvider: TimelineProvider {
    func placeholder(in context: Context) -> MeteoEntry {
        let w = WeatherSnapshot(temperature: 12, weatherCode: 3, isDay: true, rainProbability: 30, rainAmount: 0.4)
        let s = WidgetSnapshot(commune: "Votre commune", latitude: 0, longitude: 0, local: w,
                               regional: RegionalWeather(cityName: "Ville", regionName: "Région", weather: w),
                               vigilance: .none, updatedAt: .now)
        return MeteoEntry(date: .now, snapshot: s, message: nil, isStale: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (MeteoEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        Task { completion(await Refresher.refresh()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MeteoEntry>) -> Void) {
        Task {
            let entry = await Refresher.refresh()
            let next = Date().addingTimeInterval(MeteoConfig.refreshInterval)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}
