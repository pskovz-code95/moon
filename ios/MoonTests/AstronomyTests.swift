import Foundation
import XCTest
#if canImport(Moon)
@testable import Moon
#else
@testable import MoonAstronomy
#endif

/// Проверка расчётов по timeanddate.com (Псков, декабрь 2026, время московское)
/// и по известным моментам фаз. Europe/Moscow задан только здесь: приложение
/// берёт часовой пояс из настроек или системы.
final class AstronomyTests: XCTestCase {
    let msk = TimeZone(identifier: "Europe/Moscow")!
    var cal: MoonCalendar { MoonCalendar(timeZone: msk, place: .pskov) }

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = msk
        return c.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    func hm(_ d: Date?) -> String {
        guard let d else { return "—" }
        var c = Calendar(identifier: .gregorian)
        c.timeZone = msk
        let x = c.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", x.hour!, x.minute!)
    }

    func assertClose(_ a: Date?, _ b: Date, minutes: Double, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard let a else { return XCTFail("\(what): нет события", file: file, line: line) }
        let diff = abs(a.timeIntervalSince(b)) / 60
        XCTAssertLessThanOrEqual(diff, minutes, "\(what): \(hm(a)) против \(hm(b))", file: file, line: line)
    }

    /// Пример 47.a у Миуса: 12 апреля 1992 г., 0h TD.
    func testMeeusExample47a() {
        let jde = 2_448_724.5
        let jdUT = jde - Astro.deltaT(jde) / 86400
        let m = Astro.moon(jdUT: jdUT)
        XCTAssertEqual(m.longitude, 133.167265, accuracy: 0.003)
        XCTAssertEqual(m.latitude, -3.229126, accuracy: 0.001)
        XCTAssertEqual(m.distanceKm, 368_409.7, accuracy: 1)
        XCTAssertEqual(m.rightAscension, 134.688470, accuracy: 0.005)
        XCTAssertEqual(m.declination, 13.768368, accuracy: 0.003)
    }

    /// Пример 25.a у Миуса: 13 октября 1992 г., 0h TD.
    func testMeeusExample25a() {
        let jde = 2_448_908.5
        let s = Astro.sun(jdUT: jde - Astro.deltaT(jde) / 86400)
        XCTAssertEqual(s.longitude, 199.90895, accuracy: 0.01)
        XCTAssertEqual(s.declination, -7.78507, accuracy: 0.01)
    }

    /// Фазы декабря 2026 г. по timeanddate.com (МСК).
    func testPrincipalPhasesDecember2026() {
        let start = date(2026, 11, 30, 0)
        assertClose(Astro.nextPhase(270, after: start), date(2026, 12, 1, 9, 8), minutes: 3, "последняя четверть")
        assertClose(Astro.nextPhase(0, after: start), date(2026, 12, 9, 3, 51), minutes: 3, "новолуние")
        assertClose(Astro.nextPhase(90, after: start), date(2026, 12, 17, 8, 42), minutes: 3, "первая четверть")
        assertClose(Astro.nextPhase(180, after: start), date(2026, 12, 24, 4, 28), minutes: 3, "полнолуние")
        assertClose(Astro.nextPhase(270, after: date(2026, 12, 2)), date(2026, 12, 30, 21, 59), minutes: 3, "последняя четверть")
        XCTAssertEqual(cal.principalPhase(on: date(2026, 12, 9))?.phase, .newMoon)
        XCTAssertEqual(cal.principalPhase(on: date(2026, 12, 24))?.phase, .fullMoon)
        XCTAssertNil(cal.principalPhase(on: date(2026, 12, 4)))
    }

    /// 4 декабря 2026, как на снимке Lúan: Луна над горизонтом ~4:00–14:00, Солнце ~9:30–16:20.
    func testDecember4Pskov() {
        let d = cal.day(date(2026, 12, 4))
        assertClose(d.moon.rises.first, date(2026, 12, 4, 4, 11), minutes: 3, "восход Луны")
        assertClose(d.moon.sets.first, date(2026, 12, 4, 14, 3), minutes: 3, "заход Луны")
        assertClose(d.moon.transits.first, date(2026, 12, 4, 9, 15), minutes: 3, "кульминация Луны")
        assertClose(d.sun.rises.first, date(2026, 12, 4, 9, 30), minutes: 2, "восход Солнца")
        assertClose(d.sun.sets.first, date(2026, 12, 4, 16, 23), minutes: 2, "заход Солнца")
        XCTAssertEqual(d.phaseName, "Убывающая Луна")
        XCTAssertEqual(d.illumination, 0.206, accuracy: 0.02)
    }

    /// Дни без восхода или без захода Луны.
    func testDaysWithoutRiseOrSet() {
        let d1 = cal.day(date(2026, 12, 1))
        XCTAssertTrue(d1.moon.rises.isEmpty, "1 декабря восхода нет")
        assertClose(d1.moon.sets.first, date(2026, 12, 1, 13, 51), minutes: 3, "заход 1 дек")
        let d16 = cal.day(date(2026, 12, 16))
        XCTAssertTrue(d16.moon.sets.isEmpty, "16 декабря захода нет")
        assertClose(d16.moon.rises.first, date(2026, 12, 16, 12, 54), minutes: 3, "восход 16 дек")
        let d23 = cal.day(date(2026, 12, 23))
        XCTAssertTrue(d23.moon.transits.isEmpty, "23 декабря кульминации нет")
    }

    /// Весь декабрь 2026: каждое время в пределах 3 минут от timeanddate.com.
    func testWholeDecemberAgainstTimeAndDate() {
        for (day, ref) in TimeAndDateDecember2026.rows {
            let d = cal.day(date(2026, 12, day))
            check(d.moon.rises.first, ref.moonrise, day, "восход Луны")
            check(d.moon.sets.first, ref.moonset, day, "заход Луны")
            check(d.sun.rises.first, ref.sunrise, day, "восход Солнца")
            check(d.sun.sets.first, ref.sunset, day, "заход Солнца")
        }
    }

    private func check(_ got: Date?, _ ref: String?, _ day: Int, _ what: String) {
        guard let ref else {
            XCTAssertNil(got, "\(day) дек, \(what): у timeanddate нет, у нас \(hm(got))")
            return
        }
        let p = ref.split(separator: ":").map { Int($0)! }
        assertClose(got, date(2026, 12, day, p[0], p[1]), minutes: 3, "\(day) дек, \(what)")
    }

    func testLunarDays() {
        // Новолуние 9 декабря в 3:51, восход Луны в тот же день в 10:56.
        let days = cal.lunarDays(on: date(2026, 12, 9))
        XCTAssertEqual(days.map(\.number).suffix(2), [1, 2])
        XCTAssertEqual(cal.lunarDay(at: date(2026, 12, 9, 12)).number, 2)
        XCTAssertEqual(cal.lunarDay(at: date(2026, 12, 9, 5)).number, 1)
        let month = cal.lunarMonth(containing: date(2026, 12, 20))
        XCTAssertEqual(month.end.timeIntervalSince(month.start) / 86400, 29.5, accuracy: 0.5)
    }

    func testTimeZoneMovesDayBoundaries() {
        let tokyo = MoonCalendar(timeZone: TimeZone(identifier: "Asia/Tokyo")!, place: .pskov)
        let b = tokyo.dayBounds(date(2026, 12, 4, 12))
        XCTAssertEqual(b.end.timeIntervalSince(b.start), 86400)
        XCTAssertEqual(tokyo.calendar.component(.hour, from: b.start), 0)
        let mskStart = cal.dayBounds(date(2026, 12, 4, 12)).start
        XCTAssertEqual(mskStart.timeIntervalSince(b.start), 6 * 3600)
    }
}
