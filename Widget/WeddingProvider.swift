import CoreLocation
import MeteoCore
import WidgetKit

enum WeddingState {
    case wedding(WeddingSnapshot, isStale: Bool)
    case noEvent
    case denied
    case unavailable
}

struct WeddingEntry: TimelineEntry {
    let date: Date
    let state: WeddingState
}

struct WeddingProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeddingEntry {
        let start = Date.now.addingTimeInterval(12 * 86_400)
        let sample = WeddingSnapshot(
            title: "Alex & Sam", start: start, end: start.addingTimeInterval(3600), isAllDay: false,
            city: "Lille", latitude: 50.6292, longitude: 3.0573,
            forecast: DailyForecast(day: Presentation.isoDay(start), maximum: 21, minimum: 12, weatherCode: 1))
        return WeddingEntry(date: .now, state: .wedding(sample, isStale: false))
    }

    func getSnapshot(in context: Context, completion: @escaping (WeddingEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        Task { completion(await WeddingRefresher.entries(at: [.now])[0]) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WeddingEntry>) -> Void) {
        Task {
            // Timeline légère : maintenant et minuit (le « J-x » change), rien à la minute.
            let now = Date.now
            let calendar = Calendar.current
            let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
                ?? now.addingTimeInterval(86_400)
            let entries = await WeddingRefresher.entries(at: [now, midnight])
            let reload = min(now.addingTimeInterval(60 * 60), midnight)
            completion(Timeline(entries: entries, policy: .after(reload)))
        }
    }
}

enum WeddingRefresher {
    /// Une entrée par date demandée ; la première est « maintenant » et sert de dernier état connu.
    static func entries(at dates: [Date]) async -> [WeddingEntry] {
        let now = dates[0]
        let previous = WeddingStore.load()
        switch WeddingCalendar.read(now: now) {
        case .denied:
            WeddingStore.save(nil)
            return dates.map { WeddingEntry(date: $0, state: .denied) }

        case .unavailable:
            return dates.map { date in
                if let previous, previous.isStillRelevant(on: date) {
                    return WeddingEntry(date: date, state: .wedding(previous, isStale: true))
                }
                return WeddingEntry(date: date, state: .unavailable)
            }

        case .events(let events):
            var result: [WeddingEntry] = []
            var resolved: (event: CalendarCandidate, snapshot: WeddingSnapshot)?
            for (index, date) in dates.enumerated() {
                // Le choix est refait pour chaque date : à minuit, l'événement de la veille disparaît.
                guard let event = Wedding.next(among: events, now: date) else {
                    if index == 0 { WeddingStore.save(nil) }
                    result.append(WeddingEntry(date: date, state: .noEvent))
                    continue
                }
                let snapshot: WeddingSnapshot
                if let resolved, resolved.event == event {
                    snapshot = resolved.snapshot
                } else {
                    snapshot = await resolve(event, now: date, previous: previous)
                    resolved = (event, snapshot)
                }
                if index == 0 { WeddingStore.save(snapshot) }
                result.append(WeddingEntry(date: date, state: .wedding(snapshot, isStale: false)))
            }
            return result
        }
    }

    /// Complète l'événement avec la ville, les coordonnées et la météo du jour J.
    private static func resolve(_ event: CalendarCandidate, now: Date, previous: WeddingSnapshot?) async -> WeddingSnapshot {
        var snapshot = WeddingSnapshot(title: Wedding.displayTitle(event.title) ?? Wedding.prefix,
                                       start: event.start, end: event.end, isAllDay: event.isAllDay,
                                       placeKey: event.placeKey, latitude: event.latitude, longitude: event.longitude)
        guard let key = event.placeKey else { return snapshot }  // pas de lieu : ni météo ni heure dorée
        let samePlace = previous?.placeKey == key ? previous : nil

        if let samePlace, samePlace.city != nil, samePlace.latitude != nil {
            // Lieu déjà trouvé : on ne sollicite pas à nouveau le géocodage (limité par Apple).
            snapshot.city = samePlace.city
            snapshot.latitude = samePlace.latitude
            snapshot.longitude = samePlace.longitude
        } else if let latitude = event.latitude, let longitude = event.longitude {
            snapshot.city = await Refresher.place(for: CLLocation(latitude: latitude, longitude: longitude)).commune
        } else if let text = Wedding.searchText(event.location) {
            let placemark = try? await CLGeocoder()
                .geocodeAddressString(text, in: nil, preferredLocale: Locale(identifier: "fr_FR"))
                .first
            snapshot.city = placemark?.locality
            snapshot.latitude = placemark?.location?.coordinate.latitude ?? samePlace?.latitude
            snapshot.longitude = placemark?.location?.coordinate.longitude ?? samePlace?.longitude
        }

        guard let latitude = snapshot.latitude, let longitude = snapshot.longitude,
              Wedding.isWithinForecast(days: snapshot.daysUntil(from: now)) else { return snapshot }
        let day = Presentation.isoDay(snapshot.day(on: now))
        if let data = try? await Refresher.fetch(OpenMeteo.dayURL(latitude: latitude, longitude: longitude, day: day)),
           let forecast = try? OpenMeteo.parseDaily(data).first(where: { $0.day == day }) {
            snapshot.forecast = forecast
        } else if samePlace?.forecast?.day == day {
            snapshot.forecast = samePlace?.forecast  // réseau en échec : dernière prévision connue pour ce jour
        }
        return snapshot
    }
}
