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

@Suite struct SunDayTests {
    /// Levers de soleil publiés, à quelques minutes près (heure locale de Paris).
    @Test(arguments: [
        (6, 21, 48.8566, 2.3522, 5, 47),    // Paris, été
        (12, 21, 48.8566, 2.3522, 8, 41),   // Paris, hiver
        (6, 21, 50.6292, 3.0573, 5, 35),    // Lille, été
        (12, 21, 50.6292, 3.0573, 8, 45),   // Lille, hiver
    ])
    func lever(month: Int, day: Int, latitude: Double, longitude: Double, hour: Int, minute: Int) throws {
        let sun = Sun.day(year: 2027, month: month, day: day, latitude: latitude, longitude: longitude)
        let sunrise = try #require(sun.sunrise)
        #expect(abs(sunrise.timeIntervalSince(date(2027, month, day, hour, minute))) < 4 * 60)
        let golden = try #require(sun.morningGolden)
        #expect(golden.start == sunrise)
        #expect(golden.duration > 30 * 60 && golden.duration < 100 * 60)
    }

    @Test func memeHeureDoreeDuSoirQuAvant() {
        let sun = Sun.day(year: 2027, month: 6, day: 19, latitude: 48.8566, longitude: 2.3522)
        #expect(sun.eveningGolden == Sun.eveningGoldenHour(year: 2027, month: 6, day: 19,
                                                          latitude: 48.8566, longitude: 2.3522))
    }

    @Test(arguments: [6, 12])  // soleil de minuit, nuit polaire
    func regionPolaire(month: Int) {
        #expect(Sun.day(year: 2027, month: month, day: 21, latitude: 78, longitude: 15) == SunDay())
    }
}

@Suite struct DaylightTests {
    private let latitude = 48.8566, longitude = 2.3522

    private func daylight(_ now: Date) -> Daylight {
        Daylight(now: now, latitude: latitude, longitude: longitude, calendar: paris)
    }

    private var june19: SunDay { Sun.day(year: 2027, month: 6, day: 19, latitude: latitude, longitude: longitude) }

    @Test func prochainMomentAuFilDeLaJournee() throws {
        let day = june19
        let sunrise = try #require(day.sunrise)
        let morningEnd = try #require(day.morningGoldenEnd)
        let eveningStart = try #require(day.eveningGoldenStart)
        let sunset = try #require(day.sunset)

        #expect(daylight(date(2027, 6, 19, 1)).next == .init(kind: .sunrise, date: sunrise))
        #expect(daylight(sunrise).next == .init(kind: .morningGoldenEnd, date: morningEnd))
        #expect(daylight(morningEnd).next == .init(kind: .eveningGoldenStart, date: eveningStart))
        #expect(daylight(eveningStart).next == .init(kind: .sunset, date: sunset))
        #expect(!daylight(eveningStart).isTomorrow)
    }

    @Test func apresLeCoucherOnMontreDemain() throws {
        let sunset = try #require(june19.sunset)
        let tomorrow = Sun.day(year: 2027, month: 6, day: 20, latitude: latitude, longitude: longitude)
        let evening = daylight(sunset)
        #expect(evening.isTomorrow)
        #expect(evening.day == tomorrow)
        #expect(evening.next?.kind == .sunrise)
        #expect(evening.next?.date == tomorrow.sunrise)

        let afterMidnight = daylight(date(2027, 6, 20))
        #expect(!afterMidnight.isTomorrow)
        #expect(afterMidnight.day == tomorrow)
    }

    @Test func prochaineHeureDoree() {
        let day = june19
        #expect(daylight(date(2027, 6, 19, 1)).upcomingGolden(after: date(2027, 6, 19, 1)) == day.morningGolden)
        #expect(daylight(date(2027, 6, 19, 12)).upcomingGolden(after: date(2027, 6, 19, 12)) == day.eveningGolden)
    }

    @Test func timelineLegere() throws {
        let now = date(2027, 6, 19, 1)
        let dates = Daylight.timelineDates(now: now, latitude: latitude, longitude: longitude, calendar: paris)
        let day = june19
        #expect(dates == [now, try #require(day.sunrise), try #require(day.morningGoldenEnd),
                          try #require(day.eveningGoldenStart), try #require(day.sunset), date(2027, 6, 20)])
    }

    @Test func sansLeverNiCoucher() {
        let now = date(2027, 6, 21, 12)
        let polar = Daylight(now: now, latitude: 78, longitude: 15, calendar: paris)
        #expect(polar.day == SunDay())
        #expect(!polar.isTomorrow)
        #expect(polar.next == nil)
        #expect(polar.upcomingGolden(after: now) == nil)
        #expect(Daylight.timelineDates(now: now, latitude: 78, longitude: 15, calendar: paris)
                == [now, date(2027, 6, 22)])
    }
}
