import Foundation
import Testing
@testable import MeteoCore

private let openMeteoJSON = Data("""
{"latitude":48.85,"longitude":2.35,"current":{"time":"2026-12-06T11:00","interval":900,"temperature_2m":4.0,"weather_code":61,"is_day":1},
"hourly":{"time":["a","b","c","d"],"precipitation_probability":[90,10,60,40],"precipitation":[5.0,0.0,0.4,0.8]}}
""".utf8)

@Suite struct OpenMeteoTests {
    @Test func parseIgnoreHeureEcoulee() throws {
        let w = try OpenMeteo.parse(openMeteoJSON)
        #expect(w.temperature == 4.0)
        #expect(w.weatherCode == 61)
        #expect(w.isDay)
        #expect(w.rainProbability == 60)
        #expect(abs((w.rainAmount) - 1.2) < 0.001)
    }

    @Test func parseSansHorairesNiValeursNulles() throws {
        let json = #"{"current":{"temperature_2m":-1.6,"weather_code":0,"is_day":0},"hourly":{"precipitation_probability":[null,null],"precipitation":null}}"#
        let w = try OpenMeteo.parse(Data(json.utf8))
        #expect(w.rainProbability == 0)
        #expect(w.rainAmount == 0)
        #expect(!(w.isDay))
    }

    @Test func reponseInvalide() {
        #expect(throws: OpenMeteoError.invalidResponse) { try OpenMeteo.parse(Data("{}".utf8)) }
    }

    @Test func url() {
        let s = OpenMeteo.url(latitude: 48.8566, longitude: 2.3522).absoluteString
        #expect(s.contains("latitude=48.8566") && s.contains("longitude=2.3522") && s.contains("timezone=auto"))
    }
}

@Suite struct PresentationTests {
    @Test func temperature() {
        for (t, expected) in [(4.4, "4°"), (-2.6, "-3°"), (-0.2, "0°"), (19.5, "20°")] {
            #expect(Presentation.temperature(t) == expected)
        }
    }

    @Test func pluie() {
        #expect(Presentation.rain(probability: 5, amount: 0) == "Pas de pluie")
        #expect(Presentation.rain(probability: 70, amount: 1.24) == "Pluie 70 % · 1,2 mm")
        #expect(Presentation.rain(probability: 40, amount: 0) == "Pluie 40 %")
    }

    @Test func icones() {
        #expect(Presentation.symbol(code: 0, isDay: true) == "sun.max.fill")
        #expect(Presentation.symbol(code: 0, isDay: false) == "moon.stars.fill")
        #expect(Presentation.symbol(code: 95, isDay: true) == "cloud.bolt.rain.fill")
        #expect(Presentation.symbol(code: 12345, isDay: true) == "cloud.fill")
    }
}

@Suite struct RegionsTests {
    @Test func compte() {
        #expect(Regions.all.count == 18)  // 13 métropolitaines + 5 outre-mer
        #expect(Regions.all.prefix(13).count == 13)
    }

    @Test func prefectures() {
        let cases = [
            ("Île-de-France", "Paris"), ("Ile de France", "Paris"),
            ("Provence-Alpes-Côte d’Azur", "Marseille"), ("Provence-Alpes-Côte d'Azur", "Marseille"),
            ("Bretagne", "Rennes"), ("GRAND EST", "Strasbourg"), ("Centre-Val de Loire", "Orléans"),
            ("La Réunion", "Saint-Denis"), ("Reunion", "Saint-Denis"), ("French Guiana", "Cayenne"),
            ("Corse", "Ajaccio"), ("Guadeloupe", "Basse-Terre"), ("Occitanie", "Toulouse"),
        ]
        for (area, city) in cases {
            #expect(Regions.city(forAdministrativeArea: area)?.city == city)
        }
    }

    @Test func inconnue() {
        #expect(Regions.city(forAdministrativeArea: "Bavière") == nil)
        #expect(Regions.city(forAdministrativeArea: nil) == nil)
        #expect(Regions.city(forAdministrativeArea: "") == nil)
    }
}

private func alert(level: String, type: String, onset: String, expires: String,
                   status: String = "Actual", msgType: String = "Alert") -> String {
    """
    {"alert":{"status":"\(status)","msgType":"\(msgType)","info":[{"event":"x","onset":"\(onset)","expires":"\(expires)",
    "parameter":[{"valueName":"awareness_level","value":"\(level)"},{"valueName":"awareness_type","value":"\(type)"}]}]},"uuid":"u"}
    """
}

@Suite struct VigilanceTests {
    // 2026-12-06 12:00 à Paris (UTC+1)
    let now = ISO8601DateFormatter().date(from: "2026-12-06T12:00:00+01:00")!
    var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Paris")!
        return c
    }

    func feed(_ alerts: [String]) -> Data {
        Data("{\"warnings\":[\(alerts.joined(separator: ","))]}".utf8)
    }

    @Test func fluxVide() throws {
        #expect(try Meteoalarm.strongest(from: Data(#"{"warnings":[]}"#.utf8), now: now, calendar: cal) == nil)
        #expect(VigilanceStatus.none.text == "Pas de vigilance")
    }

    @Test func plusForteGagne() throws {
        let data = feed([
            alert(level: "2; yellow; Moderate", type: "1; Wind", onset: "2026-12-06T08:00:00+01:00", expires: "2026-12-06T23:59:00+01:00"),
            alert(level: "3; orange; Severe", type: "3; Thunderstorm", onset: "2026-12-06T10:00:00+01:00", expires: "2026-12-07T06:00:00+01:00"),
            alert(level: "1; green; Minor", type: "10; Rain", onset: "2026-12-06T10:00:00+01:00", expires: "2026-12-07T06:00:00+01:00"),
        ])
        let v = try #require(try Meteoalarm.strongest(from: data, now: now, calendar: cal))
        #expect(v == Vigilance(level: .orange, phenomenon: "Orages"))
        #expect(v.label == "Orange · Orages")
    }

    @Test func ignoreExpireeDemainAnnuleeEtTest() throws {
        let data = feed([
            alert(level: "4; red; Extreme", type: "5; High temperature", onset: "2026-12-05T08:00:00+01:00", expires: "2026-12-06T09:00:00+01:00"),
            alert(level: "4; red; Extreme", type: "5; High temperature", onset: "2026-12-07T00:00:00+01:00", expires: "2026-12-07T23:00:00+01:00"),
            alert(level: "4; red; Extreme", type: "5; High temperature", onset: "2026-12-06T08:00:00+01:00", expires: "2026-12-06T23:00:00+01:00", msgType: "Cancel"),
            alert(level: "4; red; Extreme", type: "5; High temperature", onset: "2026-12-06T08:00:00+01:00", expires: "2026-12-06T23:00:00+01:00", status: "Test"),
        ])
        #expect(try Meteoalarm.strongest(from: data, now: now, calendar: cal) == nil)
    }

    @Test func phenomeneInconnuUtiliseEvent() throws {
        let data = feed([alert(level: "4; red; Extreme", type: "99; ?", onset: "2026-12-06T08:00:00+01:00", expires: "2026-12-06T23:00:00+01:00")])
        let v = try #require(try Meteoalarm.strongest(from: data, now: now, calendar: cal))
        #expect(v.level == .red)
        #expect(v.phenomenon == "x")
    }

    @Test func jsonInvalide() {
        #expect(throws: MeteoalarmError.invalidResponse) { try Meteoalarm.strongest(from: Data("<xml/>".utf8)) }
    }
}

@Suite struct SnapshotTests {
    let w = WeatherSnapshot(temperature: 5, weatherCode: 3, isDay: true, rainProbability: 0, rainAmount: 0)

    @Test func completeAvecAncienEtat() {
        let old = WidgetSnapshot(commune: "Vannes", latitude: 1, longitude: 2, local: w,
                                 regional: RegionalWeather(cityName: "Rennes", regionName: "Bretagne", weather: w),
                                 vigilance: .none, updatedAt: .distantPast)
        let new = WidgetSnapshot(commune: "Vannes", latitude: 1, longitude: 2, local: w, regional: nil,
                                 vigilance: .unknown, updatedAt: .now)
        let (merged, stale) = new.filled(from: old)
        #expect(stale)
        #expect(merged.regional?.cityName == "Rennes")
        #expect(merged.vigilance == VigilanceStatus.none)
    }

    @Test func rienAFusionner() {
        let s = WidgetSnapshot(commune: "A", latitude: 0, longitude: 0, local: w, regional: nil, vigilance: .none, updatedAt: .now)
        #expect(!(s.filled(from: nil).isPartlyStale))
    }

    @Test func codable() throws {
        let s = WidgetSnapshot(commune: "A", latitude: 0, longitude: 0, local: w, regional: nil,
                               vigilance: .active(Vigilance(level: .red, phenomenon: "Vent")), updatedAt: Date(timeIntervalSince1970: 0))
        let back = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(s))
        #expect(back == s)
    }
}

private let dailyJSON = Data("""
{"daily":{"time":["2026-12-06","2026-12-07","2026-12-08"],"temperature_2m_max":[8.4,-0.2,3.5],"temperature_2m_min":[2.1,-4.6,null],"weather_code":[3,71,61]}}
""".utf8)

@Suite struct ForecastTests {
    @Test func parseJoursIgnoreCeuxIncomplets() throws {
        let d = try OpenMeteo.parseDaily(dailyJSON)
        #expect(d.count == 2)
        #expect(d[0] == DailyForecast(day: "2026-12-06", maximum: 8.4, minimum: 2.1, weatherCode: 3))
        #expect(Presentation.temperature(d[1].minimum) == "-5°")
    }

    @Test func parseReponseInvalide() {
        #expect(throws: OpenMeteoError.invalidResponse) { try OpenMeteo.parseDaily(Data("{}".utf8)) }
        #expect(throws: OpenMeteoError.invalidResponse) {
            try OpenMeteo.parseDaily(Data(#"{"daily":{"time":[],"temperature_2m_max":[],"temperature_2m_min":[],"weather_code":[]}}"#.utf8))
        }
    }

    @Test func urlJournaliere() {
        let s = OpenMeteo.dailyURL(latitude: 48.8566, longitude: 2.3522).absoluteString
        #expect(s.contains("daily=temperature_2m_max,temperature_2m_min,weather_code") && s.contains("forecast_days=3"))
    }

    @Test(arguments: [("2026-12-06", "dim."), ("2026-12-07", "lun."), ("2026-12-08", "mar."), ("2026-12-12", "sam."), ("x", "")])
    func jourAbrege(iso: String, expected: String) {
        #expect(Presentation.shortDayFr(isoDay: iso) == expected)
    }

    @Test func dateEnToutesLettres() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let d6 = cal.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 10))!
        let d1 = cal.date(from: DateComponents(year: 2026, month: 2, day: 1, hour: 10))!
        #expect(Presentation.dateFr(d6, calendar: cal) == "6 décembre")
        #expect(Presentation.dateFr(d1, calendar: cal) == "1er février")
        #expect(Presentation.isoDay(d6, calendar: cal) == "2026-12-06")
    }

    @Test func joursPassesDisparaissent() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let snap = ThemeSnapshot(commune: "X", latitude: 0, longitude: 0,
                                 forecasts: try OpenMeteo.parseDaily(Data("""
                                 {"daily":{"time":["2026-12-06","2026-12-07","2026-12-08"],"temperature_2m_max":[1,2,3],"temperature_2m_min":[0,1,2],"weather_code":[0,1,2]}}
                                 """.utf8)), updatedAt: .now)
        let next = cal.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 0, minute: 1))!
        #expect(snap.upcoming(on: next, calendar: cal).map(\.day) == ["2026-12-07", "2026-12-08"])
    }
}

