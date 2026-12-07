import EventKit
import Foundation
import MeteoCore

/// Lecture seule du calendrier. L'autorisation est demandée par l'app ; l'extension ne peut que la constater.
enum WeddingCalendar {
    enum Reading {
        case events([CalendarCandidate])
        /// Accès refusé, jamais demandé ou limité à l'écriture.
        case denied
        /// Base du calendrier illisible pour l'instant (iPhone verrouillé, par exemple).
        case unavailable
    }

    static func read(now: Date) -> Reading {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return .denied }
        let store = EKEventStore()
        // Aucun calendrier visible malgré l'autorisation : la base n'est pas lisible, ce n'est pas « aucun mariage ».
        guard !store.calendars(for: .event).isEmpty else { return .unavailable }
        let start = Calendar.current.startOfDay(for: now)
        guard let end = Calendar.current.date(byAdding: .month, value: Wedding.searchMonths, to: now) else { return .unavailable }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let candidates: [CalendarCandidate] = store.events(matching: predicate).compactMap { event in
            // On ne copie que les événements « PUOE » : l'extension a peu de mémoire.
            guard event.status != .canceled, let title = event.title, Wedding.displayTitle(title) != nil else { return nil }
            let coordinate = event.structuredLocation?.geoLocation?.coordinate
            return CalendarCandidate(title: title, start: event.startDate, end: event.endDate, isAllDay: event.isAllDay,
                                     location: event.location ?? event.structuredLocation?.title,
                                     latitude: coordinate?.latitude, longitude: coordinate?.longitude)
        }
        return .events(candidates)
    }
}
