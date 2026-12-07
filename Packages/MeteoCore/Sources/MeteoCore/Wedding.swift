import Foundation

/// Un événement du calendrier, réduit à ce qui sert au widget « Prochain mariage » (sans EventKit).
public struct CalendarCandidate: Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    /// Texte du lieu tel que saisi dans le calendrier.
    public var location: String?
    /// Coordonnées jointes à l'événement, si le calendrier les connaît.
    public var latitude: Double?
    public var longitude: Double?

    public init(title: String, start: Date, end: Date, isAllDay: Bool,
                location: String? = nil, latitude: Double? = nil, longitude: Double? = nil) {
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.location = location
        self.latitude = latitude
        self.longitude = longitude
    }

    /// Identifie le lieu : tant qu'elle ne change pas, la ville et les coordonnées déjà trouvées restent valables.
    public var placeKey: String? {
        let text = Wedding.searchText(location) ?? ""
        if let latitude, let longitude {
            return String(format: "%.4f,%.4f|", latitude, longitude) + text
        }
        return text.isEmpty ? nil : text
    }
}

/// Ce que le widget affiche pour l'événement retenu ; sauvegardé tel quel comme « dernier état connu ».
public struct WeddingSnapshot: Codable, Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    public var placeKey: String?
    public var city: String?
    public var latitude: Double?
    public var longitude: Double?
    /// Météo du jour J, seulement si elle est dans l'horizon de prévision.
    public var forecast: DailyForecast?

    public init(title: String, start: Date, end: Date, isAllDay: Bool, placeKey: String? = nil, city: String? = nil,
                latitude: Double? = nil, longitude: Double? = nil, forecast: DailyForecast? = nil) {
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.placeKey = placeKey
        self.city = city
        self.latitude = latitude
        self.longitude = longitude
        self.forecast = forecast
    }

    /// Le « jour J » vu depuis `now` : le jour de début, ou aujourd'hui si l'événement a déjà commencé.
    public func day(on now: Date, calendar: Calendar = .current) -> Date {
        max(calendar.startOfDay(for: start), calendar.startOfDay(for: now))
    }

    public func daysUntil(from now: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: day(on: now, calendar: calendar)).day ?? 0
    }

    /// Faux dès le lendemain du dernier jour de l'événement.
    public func isStillRelevant(on now: Date, calendar: Calendar = .current) -> Bool {
        Wedding.lastDay(start: start, end: end, calendar: calendar) >= calendar.startOfDay(for: now)
    }

    /// Heure de début, si elle a un sens ce jour-là (ni journée entière, ni événement commencé un jour précédent).
    public func displayTime(on now: Date, calendar: Calendar = .current) -> String? {
        guard !isAllDay, calendar.isDate(start, inSameDayAs: day(on: now, calendar: calendar)) else { return nil }
        return Presentation.timeFr(start, calendar: calendar)
    }
}

/// Règles du widget « Prochain mariage ».
public enum Wedding {
    public static let prefix = "PUOE"
    public static let searchMonths = 24
    /// Open-Meteo prévoit 16 jours, aujourd'hui compris.
    public static let forecastDays = 16

    /// Titre à afficher si l'événement concerne un mariage, sinon `nil`.
    public static func displayTitle(_ title: String) -> String? {
        let trimmed = title.drop(while: \.isWhitespace)
        guard trimmed.prefix(prefix.count).uppercased() == prefix else { return nil }
        let rest = trimmed.dropFirst(prefix.count)
            .drop { $0.isWhitespace || "-–—:|".contains($0) }
        let result = String(rest).trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? prefix : result
    }

    /// Dernier jour touché par l'événement (une fin à minuit pile ne compte pas pour le jour suivant).
    static func lastDay(start: Date, end: Date, calendar: Calendar) -> Date {
        calendar.startOfDay(for: max(start, end.addingTimeInterval(-1)))
    }

    /// Le prochain événement « PUOE » : un événement du jour reste affiché jusqu'à minuit,
    /// mais cède la place à un autre événement du même jour qui n'est pas terminé.
    public static func next(among events: [CalendarCandidate], now: Date, calendar: Calendar = .current) -> CalendarCandidate? {
        let today = calendar.startOfDay(for: now)
        guard let limit = calendar.date(byAdding: .month, value: searchMonths, to: now) else { return nil }
        func order(_ e: CalendarCandidate) -> (Date, Int, Date) {
            (max(calendar.startOfDay(for: e.start), today), e.end > now ? 0 : 1, e.start)
        }
        return events
            .filter {
                displayTitle($0.title) != nil && $0.start <= limit
                    && lastDay(start: $0.start, end: $0.end, calendar: calendar) >= today
            }
            .min { order($0) < order($1) }
    }

    /// « Aujourd'hui », « Demain » ou « J-12 ».
    public static func countdown(days: Int) -> String {
        switch days {
        case ...0: "Aujourd’hui"
        case 1: "Demain"
        default: "J-\(days)"
        }
    }

    public static func isWithinForecast(days: Int) -> Bool {
        (0..<forecastDays).contains(days)
    }

    /// Texte du lieu prêt à être géocodé ; `nil` s'il est vide ou si c'est un lien de visioconférence.
    public static func searchText(_ location: String?) -> String? {
        guard let location else { return nil }
        let text = location
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        return text.isEmpty || text.lowercased().hasPrefix("http") ? nil : text
    }
}

extension Presentation {
    private static let shortMonths = ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.",
                                      "août", "sept.", "oct.", "nov.", "déc."]

    /// « sam. 19 juin » ; pour une autre année que celle en cours : « 19 juin 2028 ». Mois abrégés pour tenir sur le widget.
    public static func weddingDateFr(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let day = c.day ?? 1
        let base = "\(day == 1 ? "1er" : String(day)) \(shortMonths[(c.month ?? 1) - 1])"
        let year = c.year ?? 0
        guard year == calendar.component(.year, from: now) else { return "\(base) \(year)" }
        return shortDayFr(isoDay: isoDay(date, calendar: calendar)) + " " + base
    }

    /// « 14h » ou « 14h30 ».
    public static func timeFr(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        let minute = c.minute ?? 0
        return "\(c.hour ?? 0)h" + (minute == 0 ? "" : String(format: "%02d", minute))
    }
}
