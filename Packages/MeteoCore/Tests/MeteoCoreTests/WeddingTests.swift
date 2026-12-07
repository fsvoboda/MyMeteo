import Foundation
import Testing
@testable import MeteoCore

private let paris: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Paris")!
    return c
}()

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    paris.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

private func event(_ title: String, _ start: Date, hours: Double = 2, allDay: Bool = false) -> CalendarCandidate {
    CalendarCandidate(title: title, start: start, end: start.addingTimeInterval(hours * 3600), isAllDay: allDay)
}

@Suite struct WeddingTitleTests {
    @Test(arguments: [
        ("PUOE - Alex & Sam", "Alex & Sam"),
        ("  puoe: Rendez-vous fictif", "Rendez-vous fictif"),
        ("Puoe | Domaine imaginaire ", "Domaine imaginaire"),
        ("PUOE – Essai", "Essai"),
        ("PUOE Camille", "Camille"),
        ("PUOE", "PUOE"),
        ("PUOE -  : ", "PUOE"),
    ])
    func titreNettoye(title: String, expected: String) {
        #expect(Wedding.displayTitle(title) == expected)
    }

    @Test(arguments: ["Mariage PUOE", "PUO", "", "Dentiste"])
    func titreIgnore(title: String) {
        #expect(Wedding.displayTitle(title) == nil)
    }
}

@Suite struct WeddingSelectionTests {
    let now = date(2027, 6, 7, 15)

    @Test func prochainParmiPlusieurs() {
        let events = [
            event("PUOE plus tard", date(2027, 8, 1, 14)),
            event("Autre chose", date(2027, 6, 8, 9)),
            event("PUOE hier", date(2027, 6, 6, 14)),
            event("PUOE bientôt", date(2027, 6, 19, 14)),
        ]
        #expect(Wedding.next(among: events, now: now, calendar: paris)?.title == "PUOE bientôt")
    }

    @Test func evenementDuJourTermineResteAffiche() {
        let events = [event("PUOE ce matin", date(2027, 6, 7, 9)), event("PUOE demain", date(2027, 6, 8, 9))]
        #expect(Wedding.next(among: events, now: now, calendar: paris)?.title == "PUOE ce matin")
    }

    @Test func evenementNonTermineDuJourPrioritaire() {
        let events = [event("PUOE matin", date(2027, 6, 7, 9)), event("PUOE soir", date(2027, 6, 7, 19))]
        #expect(Wedding.next(among: events, now: now, calendar: paris)?.title == "PUOE soir")
    }

    @Test func plusieursJoursEnCours() {
        let events = [event("PUOE week-end", date(2027, 6, 6, 10), hours: 48)]
        #expect(Wedding.next(among: events, now: now, calendar: paris) != nil)
    }

    @Test func finAMinuitNeDebordePas() {
        let events = [event("PUOE veille", date(2027, 6, 6, 22), hours: 2)]
        #expect(Wedding.next(among: events, now: now, calendar: paris) == nil)
    }

    @Test func horizonDeVingtQuatreMois() {
        #expect(Wedding.next(among: [event("PUOE loin", date(2029, 7, 1, 14))], now: now, calendar: paris) == nil)
        #expect(Wedding.next(among: [event("PUOE limite", date(2029, 5, 1, 14))], now: now, calendar: paris) != nil)
    }
}

@Suite struct WeddingDisplayTests {
    let wedding = WeddingSnapshot(title: "Alex & Sam", start: date(2027, 6, 19, 14, 30),
                                  end: date(2027, 6, 19, 23), isAllDay: false)

    @Test func compteARebours() {
        #expect(wedding.daysUntil(from: date(2027, 6, 7, 23, 59), calendar: paris) == 12)
        #expect(wedding.daysUntil(from: date(2027, 6, 19, 18), calendar: paris) == 0)
        #expect(Wedding.countdown(days: 12) == "J-12")
        #expect(Wedding.countdown(days: 1) == "Demain")
        #expect(Wedding.countdown(days: 0) == "Aujourd’hui")
    }

    @Test func passageALHeureDEte() {
        let w = WeddingSnapshot(title: "x", start: date(2027, 4, 1), end: date(2027, 4, 1, 23), isAllDay: true)
        #expect(w.daysUntil(from: date(2027, 3, 27), calendar: paris) == 5)
    }

    @Test func dateEtHeure() {
        #expect(Presentation.weddingDateFr(wedding.start, now: date(2027, 6, 1), calendar: paris) == "sam. 19 juin")
        #expect(Presentation.weddingDateFr(wedding.start, now: date(2026, 12, 1), calendar: paris) == "19 juin 2027")
        #expect(Presentation.weddingDateFr(date(2027, 12, 1), now: date(2027, 6, 1), calendar: paris) == "mer. 1er déc.")
        #expect(wedding.displayTime(on: date(2027, 6, 1), calendar: paris) == "14h30")
        #expect(Presentation.timeFr(date(2027, 6, 1, 9), calendar: paris) == "9h")
        var allDay = wedding
        allDay.isAllDay = true
        #expect(allDay.displayTime(on: date(2027, 6, 1), calendar: paris) == nil)
    }

    @Test func pertinenceDuDernierEtat() {
        #expect(wedding.isStillRelevant(on: date(2027, 6, 19, 23, 30), calendar: paris))
        #expect(!wedding.isStillRelevant(on: date(2027, 6, 20), calendar: paris))
    }

    @Test func horizonMeteo() {
        #expect(Wedding.isWithinForecast(days: 0))
        #expect(Wedding.isWithinForecast(days: 15))
        #expect(!Wedding.isWithinForecast(days: 16))
        let url = OpenMeteo.dayURL(latitude: 50.6292, longitude: 3.0573, day: "2027-06-19").absoluteString
        #expect(url.contains("start_date=2027-06-19") && url.contains("end_date=2027-06-19"))
    }

    @Test func lieu() {
        #expect(Wedding.searchText("Salle imaginaire\n 1 rue Exemple ") == "Salle imaginaire, 1 rue Exemple")
        #expect(Wedding.searchText("https://exemple.invalid/visio") == nil)
        #expect(Wedding.searchText("  ") == nil)
        #expect(event("PUOE", date(2027, 6, 1)).placeKey == nil)
    }
}

@Suite struct SunTests {
    /// Couchers de soleil publiés, à quelques minutes près (heure locale de Paris, sauf équateur en UTC).
    @Test(arguments: [
        (2027, 6, 21, 50.6292, 3.0573, 22, 7),    // Lille, solstice d'été
        (2027, 12, 21, 50.6292, 3.0573, 16, 44),  // Lille, solstice d'hiver
        (2027, 6, 21, 48.8566, 2.3522, 21, 58),   // Paris, été
        (2027, 12, 21, 48.8566, 2.3522, 16, 56),  // Paris, hiver
    ])
    func coucher(year: Int, month: Int, day: Int, latitude: Double, longitude: Double, hour: Int, minute: Int) throws {
        let golden = try #require(Sun.eveningGoldenHour(year: year, month: month, day: day,
                                                        latitude: latitude, longitude: longitude))
        #expect(abs(golden.end.timeIntervalSince(date(year, month, day, hour, minute))) < 4 * 60)
        #expect(golden.duration > 30 * 60 && golden.duration < 100 * 60)
    }

    @Test func equateurALEquinoxe() throws {
        let golden = try #require(Sun.eveningGoldenHour(year: 2027, month: 3, day: 20, latitude: 0, longitude: 0))
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let expected = utc.date(from: DateComponents(year: 2027, month: 3, day: 20, hour: 18, minute: 11))!
        #expect(abs(golden.end.timeIntervalSince(expected)) < 4 * 60)
        // Le soleil descend d'un degré toutes les 4 minutes : 6,833° ≈ 27 minutes.
        #expect(abs(golden.duration - 27.3 * 60) < 90)
    }

    @Test func soleilDeMinuit() {
        #expect(Sun.eveningGoldenHour(year: 2027, month: 6, day: 21, latitude: 78, longitude: 15) == nil)
    }
}
