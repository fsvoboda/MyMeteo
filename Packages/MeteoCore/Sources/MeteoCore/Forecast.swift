import Foundation

/// Prévision d'une journée (jour local du lieu, au format « 2026-12-06 »).
public struct DailyForecast: Codable, Equatable, Sendable {
    public var day: String
    public var maximum: Double
    public var minimum: Double
    public var weatherCode: Int

    public init(day: String, maximum: Double, minimum: Double, weatherCode: Int) {
        self.day = day
        self.maximum = maximum
        self.minimum = minimum
        self.weatherCode = weatherCode
    }
}

/// Ce que le widget « MyMéteo Thème » affiche ; sauvegardé tel quel comme « dernier état connu ».
public struct ThemeSnapshot: Codable, Equatable, Sendable {
    public var commune: String
    public var latitude: Double
    public var longitude: Double
    public var forecasts: [DailyForecast]
    public var updatedAt: Date

    public init(commune: String, latitude: Double, longitude: Double, forecasts: [DailyForecast], updatedAt: Date) {
        self.commune = commune
        self.latitude = latitude
        self.longitude = longitude
        self.forecasts = forecasts
        self.updatedAt = updatedAt
    }

    /// Les jours à afficher à une date donnée : les jours déjà passés disparaissent (à minuit, sans réseau).
    public func upcoming(on date: Date, calendar: Calendar = .current) -> [DailyForecast] {
        let today = Presentation.isoDay(date, calendar: calendar)
        return Array(forecasts.filter { $0.day >= today }.prefix(3))
    }
}

extension Presentation {
    static let months = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet",
                         "août", "septembre", "octobre", "novembre", "décembre"]
    static let shortDays = ["dim.", "lun.", "mar.", "mer.", "jeu.", "ven.", "sam."]

    /// « 6 décembre » (1er du mois : « 1er décembre »).
    public static func dateFr(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.day, .month], from: date)
        let day = c.day ?? 1
        return "\(day == 1 ? "1er" : String(day)) \(months[(c.month ?? 1) - 1])"
    }

    /// « 2026-12-06 » pour la date, dans le calendrier donné.
    public static func isoDay(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// « lun. », « mar. »… depuis « 2026-12-06 » ; « Auj. » et « Dem. » ne sont pas gérés ici.
    public static func shortDayFr(isoDay: String) -> String {
        let p = isoDay.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return "" }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        guard let d = cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12)) else { return "" }
        return shortDays[cal.component(.weekday, from: d) - 1]
    }
}
