import CoreLocation
import MeteoCore
import WidgetKit

struct DaylightEntry: TimelineEntry {
    let date: Date
    /// `nil` si aucune position n'a jamais été obtenue.
    let place: DaylightPlace?
    /// Vrai si la position vient de la dernière connue.
    let isStale: Bool
    var isAuthorized = true
}

struct DaylightProvider: TimelineProvider {
    func placeholder(in context: Context) -> DaylightEntry {
        DaylightEntry(date: .now, place: DaylightPlace(city: "Votre commune", latitude: 48.8566, longitude: 2.3522),
                      isStale: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (DaylightEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        Task { completion(await DaylightRefresher.refresh()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DaylightEntry>) -> Void) {
        Task {
            // Timeline légère : le décompte avance seul, une entrée par changement d'affichage.
            let current = await DaylightRefresher.refresh()
            let now = current.date
            let dates = current.place.map {
                Daylight.timelineDates(now: now, latitude: $0.latitude, longitude: $0.longitude)
            } ?? [now]
            let entries = dates.map {
                DaylightEntry(date: $0, place: current.place, isStale: current.isStale,
                              isAuthorized: current.isAuthorized)
            }
            // Rechargement horaire pour suivre la position.
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(60 * 60))))
        }
    }
}

enum DaylightRefresher {
    @MainActor
    static func refresh() async -> DaylightEntry {
        let previous = DaylightStore.load()
        let fetcher = LocationFetcher()
        guard let location = await fetcher.currentLocation() else {
            return DaylightEntry(date: .now, place: previous, isStale: previous != nil,
                                 isAuthorized: fetcher.isAuthorized)
        }
        let distance = previous.map {
            CLLocation(latitude: $0.latitude, longitude: $0.longitude).distance(from: location)
        } ?? .infinity

        // À moins de 2 km du point où la commune a été trouvée : on garde l'ensemble, sans géocodage.
        // (On ne déplace pas ce point, sinon le nom ne changerait jamais en roulant.)
        let place: DaylightPlace
        var found = true
        if let previous, previous.city != nil, distance < 2_000 {
            place = previous
        } else {
            let commune = await Refresher.place(for: location).commune
            found = commune != nil
            place = DaylightPlace(city: commune ?? (distance < 10_000 ? previous?.city : nil),
                                  latitude: location.coordinate.latitude,
                                  longitude: location.coordinate.longitude)
        }
        // Commune non trouvée : on ne remplace pas un point nommé, pour réessayer au prochain rafraîchissement.
        if found || previous?.city == nil { DaylightStore.save(place) }
        return DaylightEntry(date: .now, place: place, isStale: false)
    }
}
