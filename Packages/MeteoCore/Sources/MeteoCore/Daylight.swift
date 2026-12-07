import Foundation

/// Ce que montre le widget « Lumière du jour » à un instant donné.
public struct Daylight: Equatable, Sendable {
    public enum MomentKind: Sendable {
        case sunrise, morningGoldenEnd, eveningGoldenStart, sunset

        /// Libellé placé au-dessus du décompte.
        public var countdownLabel: String {
            switch self {
            case .sunrise: "Lever dans"
            case .morningGoldenEnd: "Fin dorée dans"
            case .eveningGoldenStart: "Heure dorée dans"
            case .sunset: "Coucher dans"
            }
        }
    }

    public struct Moment: Equatable, Sendable {
        public let kind: MomentKind
        public let date: Date
    }

    /// Jour dont on affiche les heures : aujourd'hui, ou demain une fois le soleil couché.
    public let day: SunDay
    public let isTomorrow: Bool
    /// Prochain moment à venir ; `nil` si aucun d'ici demain soir (régions polaires).
    public let next: Moment?

    public init(now: Date, latitude: Double, longitude: Double, calendar: Calendar = .current) {
        let days = Self.days(around: now, latitude: latitude, longitude: longitude, calendar: calendar)
        let today = days[1]
        isTomorrow = today.sunset.map { now >= $0 } ?? false
        day = isTomorrow ? days[2] : today
        next = Self.moments(in: days).first { $0.date > now }
    }

    /// Heures dorées du jour affiché qui ne sont pas terminées : la première est celle en cours ou la prochaine.
    public func upcomingGolden(after now: Date) -> DateInterval? {
        [day.morningGolden, day.eveningGolden].compactMap { $0 }.first { $0.end > now }
    }

    /// Instants où l'affichage change dans les 24 h : maintenant, moments solaires et minuit.
    public static func timelineDates(now: Date, latitude: Double, longitude: Double,
                                     calendar: Calendar = .current) -> [Date] {
        let horizon = now.addingTimeInterval(86_400)
        let days = days(around: now, latitude: latitude, longitude: longitude, calendar: calendar)
        var changes = moments(in: days).map(\.date)
        if let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) {
            changes.append(midnight)
        }
        return [now] + Set(changes.filter { $0 > now && $0 <= horizon }).sorted()
    }

    /// Hier, aujourd'hui et demain : aux hautes latitudes, le coucher d'hier peut tomber après minuit.
    private static func days(around now: Date, latitude: Double, longitude: Double, calendar: Calendar) -> [SunDay] {
        // On part de midi pour que le changement d'heure ne fasse pas sauter un jour.
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: now) ?? now
        return (-1...1).map { offset in
            let date = calendar.date(byAdding: .day, value: offset, to: noon)
                ?? noon.addingTimeInterval(Double(offset) * 86_400)
            return Sun.day(on: date, latitude: latitude, longitude: longitude, calendar: calendar)
        }
    }

    private static func moments(in days: [SunDay]) -> [Moment] {
        days.flatMap { day in
            [(MomentKind.sunrise, day.sunrise), (.morningGoldenEnd, day.morningGoldenEnd),
             (.eveningGoldenStart, day.eveningGoldenStart), (.sunset, day.sunset)]
                .compactMap { kind, date in date.map { Moment(kind: kind, date: $0) } }
        }
        .sorted { $0.date < $1.date }
    }
}
