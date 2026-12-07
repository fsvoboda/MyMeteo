import Foundation

/// Calcul solaire local (formules NOAA), précis à une ou deux minutes aux latitudes courantes.
public enum Sun {
    /// Hauteur du centre du soleil au coucher (réfraction et rayon apparent compris).
    static let sunsetElevation = -0.833
    static let goldenElevation = 6.0

    /// Heure dorée du soir : du moment où le soleil descend à +6° jusqu'à son coucher.
    /// `year`, `month`, `day` désignent le jour civil sur place. `nil` si le soleil ne franchit pas ces hauteurs.
    public static func eveningGoldenHour(year: Int, month: Int, day: Int, latitude: Double, longitude: Double) -> DateInterval? {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        guard let midnight = utc.date(from: DateComponents(year: year, month: month, day: day)),
              let start = crossing(of: goldenElevation, rising: false, midnightUTC: midnight, latitude: latitude, longitude: longitude),
              let sunset = crossing(of: sunsetElevation, rising: false, midnightUTC: midnight, latitude: latitude, longitude: longitude),
              sunset > start
        else { return nil }
        return DateInterval(start: start, end: sunset)
    }

    /// Même calcul pour le jour d'une date lue dans le calendrier donné.
    public static func eveningGoldenHour(on date: Date, latitude: Double, longitude: Double,
                                         calendar: Calendar = .current) -> DateInterval? {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        guard let year = c.year, let month = c.month, let day = c.day else { return nil }
        return eveningGoldenHour(year: year, month: month, day: day, latitude: latitude, longitude: longitude)
    }

    /// Lever, coucher et bornes des heures dorées d'un jour civil sur place.
    public static func day(year: Int, month: Int, day: Int, latitude: Double, longitude: Double) -> SunDay {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        guard let midnight = utc.date(from: DateComponents(year: year, month: month, day: day)) else { return SunDay() }
        func instant(_ elevation: Double, rising: Bool) -> Date? {
            crossing(of: elevation, rising: rising, midnightUTC: midnight, latitude: latitude, longitude: longitude)
        }
        return SunDay(sunrise: instant(sunsetElevation, rising: true),
                      morningGoldenEnd: instant(goldenElevation, rising: true),
                      eveningGoldenStart: instant(goldenElevation, rising: false),
                      sunset: instant(sunsetElevation, rising: false))
    }

    /// Même calcul pour le jour d'une date lue dans le calendrier donné.
    public static func day(on date: Date, latitude: Double, longitude: Double, calendar: Calendar = .current) -> SunDay {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        guard let year = c.year, let month = c.month, let day = c.day else { return SunDay() }
        return self.day(year: year, month: month, day: day, latitude: latitude, longitude: longitude)
    }

    /// Instant où le soleil franchit `elevation` degrés, en montant (matin) ou en descendant (soir).
    static func crossing(of elevation: Double, rising: Bool, midnightUTC: Date,
                         latitude: Double, longitude: Double) -> Date? {
        let rad = Double.pi / 180
        // Première estimation vers 6 h ou 18 h locales, puis affinage à l'instant trouvé.
        var minutes = (rising ? 360 : 1080) - 4 * longitude
        let side: Double = rising ? -1 : 1
        for _ in 0..<3 {
            let julianDay = (midnightUTC.timeIntervalSince1970 + minutes * 60) / 86_400 + 2_440_587.5
            let t = (julianDay - 2_451_545) / 36_525
            let meanLongitude = (280.46646 + t * (36_000.76983 + t * 0.0003032)).truncatingRemainder(dividingBy: 360)
            let anomaly = (357.52911 + t * (35_999.05029 - t * 0.0001537)) * rad
            let eccentricity = 0.016708634 - t * (0.000042037 + t * 0.0000001267)
            let center = sin(anomaly) * (1.914602 - t * (0.004817 + t * 0.000014))
                + sin(2 * anomaly) * (0.019993 - t * 0.000101) + sin(3 * anomaly) * 0.000289
            let omega = (125.04 - 1934.136 * t) * rad
            let apparentLongitude = (meanLongitude + center - 0.00569 - 0.00478 * sin(omega)) * rad
            let meanObliquity = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60
            let obliquity = (meanObliquity + 0.00256 * cos(omega)) * rad
            let declination = asin(sin(obliquity) * sin(apparentLongitude))
            let y = pow(tan(obliquity / 2), 2)
            let l0 = meanLongitude * rad
            let equationOfTime = 4 / rad * (y * sin(2 * l0) - 2 * eccentricity * sin(anomaly)
                + 4 * eccentricity * y * sin(anomaly) * cos(2 * l0)
                - 0.5 * y * y * sin(4 * l0) - 1.25 * eccentricity * eccentricity * sin(2 * anomaly))
            let cosHourAngle = (sin(elevation * rad) - sin(latitude * rad) * sin(declination))
                / (cos(latitude * rad) * cos(declination))
            guard abs(cosHourAngle) <= 1 else { return nil }
            minutes = 720 - 4 * longitude - equationOfTime + side * 4 * acos(cosHourAngle) / rad
        }
        return midnightUTC.addingTimeInterval(minutes * 60)
    }
}

/// Moments solaires d'un jour. Une valeur est `nil` si le soleil ne franchit pas la hauteur (régions polaires).
public struct SunDay: Equatable, Sendable {
    public var sunrise: Date?
    /// Fin de l'heure dorée du matin (soleil à +6°).
    public var morningGoldenEnd: Date?
    /// Début de l'heure dorée du soir (soleil à +6°).
    public var eveningGoldenStart: Date?
    public var sunset: Date?

    public init(sunrise: Date? = nil, morningGoldenEnd: Date? = nil,
                eveningGoldenStart: Date? = nil, sunset: Date? = nil) {
        self.sunrise = sunrise
        self.morningGoldenEnd = morningGoldenEnd
        self.eveningGoldenStart = eveningGoldenStart
        self.sunset = sunset
    }

    public var morningGolden: DateInterval? { Self.interval(sunrise, morningGoldenEnd) }
    public var eveningGolden: DateInterval? { Self.interval(eveningGoldenStart, sunset) }

    private static func interval(_ start: Date?, _ end: Date?) -> DateInterval? {
        guard let start, let end, end > start else { return nil }
        return DateInterval(start: start, end: end)
    }
}
