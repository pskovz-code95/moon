import Foundation
import Observation

/// Календарный день без привязки к часовому поясу: при смене пояса выбранная дата не «уезжает».
struct DayKey: Hashable, Comparable {
    var year: Int
    var month: Int
    var day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(_ date: Date, calendar: Calendar) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 2026, month: c.month ?? 1, day: c.day ?? 1)
    }

    /// Полдень этого дня в поясе календаря.
    func noon(_ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date()
    }

    func adding(days: Int, calendar: Calendar) -> DayKey {
        DayKey(calendar.date(byAdding: .day, value: days, to: noon(calendar)) ?? noon(calendar), calendar: calendar)
    }

    func addingMonths(_ n: Int, calendar: Calendar) -> DayKey {
        let first = calendar.date(from: DateComponents(year: year, month: month, day: 1, hour: 12)) ?? Date()
        let moved = calendar.date(byAdding: .month, value: n, to: first) ?? first
        return DayKey(moved, calendar: calendar)
    }

    static func < (a: DayKey, b: DayKey) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }
}

/// Состояние экранов: режим, выбранный день, открыт ли экран дня и большая Луна.
@Observable
final class AppModel {
    enum Mode: String { case gregorian, lunar
        var title: String { self == .gregorian ? "Григорианский" : "Лунный месяц" }
    }

    var mode: Mode = .gregorian
    /// Выбранный день — он подсвечен зелёным. По умолчанию сегодня.
    var selected: DayKey
    /// Любой день показанного григорианского месяца.
    var shownMonth: DayKey
    /// День внутри показанного лунного месяца.
    var lunarAnchor: DayKey
    var showingDay = false
    var showingBigMoon = false
    var showingDatePicker = false
    var showingSettings = false
    /// Текущий момент. Обновляется по таймеру и при смене даты/пояса.
    var now: Date
    @ObservationIgnored let frozenNow: Bool

    init(now: Date = Date(), calendar: Calendar, frozenNow: Bool = false) {
        self.now = now
        self.frozenNow = frozenNow
        let today = DayKey(now, calendar: calendar)
        selected = today
        shownMonth = today
        lunarAnchor = today
    }

    func tick() {
        if !frozenNow { now = Date() }
    }

    func today(_ calendar: Calendar) -> DayKey { DayKey(now, calendar: calendar) }

    func select(_ day: DayKey) {
        selected = day
        shownMonth = day
        lunarAnchor = day
    }

    func goToToday(_ calendar: Calendar) {
        select(today(calendar))
    }
}
