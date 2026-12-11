import Foundation

/// Главные фазы Луны.
public enum PrincipalPhase: Int, CaseIterable, Sendable {
    case newMoon = 0, firstQuarter = 90, fullMoon = 180, lastQuarter = 270

    public var title: String {
        switch self {
        case .newMoon: return "Новолуние"
        case .firstQuarter: return "Первая четверть"
        case .fullMoon: return "Полнолуние"
        case .lastQuarter: return "Последняя четверть"
        }
    }
    public var elongation: Double { Double(rawValue) }
}

public struct PhaseEvent: Equatable, Sendable {
    public var phase: PrincipalPhase
    public var date: Date
}

/// Лунные сутки: номер и момент начала (новолуние для 1-х суток, иначе восход Луны).
public struct LunarDay: Equatable, Sendable {
    public var number: Int
    public var start: Date
}

/// Всё, что показывает экран дня.
public struct DayAstronomy: Sendable {
    public var dayStart: Date
    public var dayEnd: Date
    /// Элонгация в местный полдень.
    public var elongation: Double
    public var illumination: Double
    public var phaseName: String
    public var principalPhase: PhaseEvent?
    public var moon: Astro.Crossings
    public var sun: Astro.Crossings
    public var lunarDays: [LunarDay]
    public var moonAge: Double
    public var isWaxing: Bool { elongation < 180 }
}

/// Расчёты для календаря в заданном часовом поясе и месте.
public struct MoonCalendar: Sendable {
    public var timeZone: TimeZone
    public var place: GeoPoint

    public init(timeZone: TimeZone, place: GeoPoint) {
        self.timeZone = timeZone
        self.place = place
    }

    public var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        c.locale = Locale(identifier: "ru_RU")
        c.firstWeekday = 2
        return c
    }

    public func dayBounds(_ date: Date) -> (start: Date, end: Date) {
        let c = calendar
        let start = c.startOfDay(for: date)
        let end = c.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86400)
        return (start, end)
    }

    /// Местный полдень дня (середина суток с учётом перевода часов).
    public func noon(_ date: Date) -> Date {
        let b = dayBounds(date)
        return Date(timeIntervalSince1970: (b.start.timeIntervalSince1970 + b.end.timeIntervalSince1970) / 2)
    }

    /// Главная фаза, если она приходится на эти местные сутки.
    public func principalPhase(on date: Date) -> PhaseEvent? {
        let b = dayBounds(date)
        let mid = noon(date)
        for phase in PrincipalPhase.allCases {
            let diff = Astro.norm180(Astro.phaseAngle(at: mid) - phase.elongation)
            guard abs(diff) < 20 else { continue }
            let t = Astro.refinePhase(phase.elongation, near: mid)
            if t >= b.start && t < b.end { return PhaseEvent(phase: phase, date: t) }
        }
        return nil
    }

    public func phaseName(elongation: Double, event: PhaseEvent?) -> String {
        if let event { return event.phase.title }
        return elongation < 180 ? "Растущая Луна" : "Убывающая Луна"
    }

    /// Номер лунных суток в момент date. 1-е сутки — от новолуния до первого восхода Луны,
    /// дальше каждые сутки начинаются с восхода.
    public func lunarDay(at date: Date) -> LunarDay {
        let newMoon = Astro.previousPhase(0, before: date)
        let rises = moonrises(from: newMoon, to: date)
        if let last = rises.last { return LunarDay(number: rises.count + 1, start: last) }
        return LunarDay(number: 1, start: newMoon)
    }

    func moonrises(from start: Date, to end: Date) -> [Date] {
        guard end > start else { return [] }
        let c = Astro.crossings(.moon, from: start, to: end, at: place)
        return c.rises
    }

    /// Все лунные сутки, которые идут в эти местные сутки, по порядку.
    public func lunarDays(on date: Date) -> [LunarDay] {
        let b = dayBounds(date)
        var result = [lunarDay(at: b.start)]
        var events: [(Date, Bool)] = Astro.crossings(.moon, from: b.start, to: b.end, at: place).rises.map { ($0, false) }
        let nm = Astro.nextPhase(0, after: b.start)
        if nm < b.end { events.append((nm, true)) }
        for (t, isNewMoon) in events.sorted(by: { $0.0 < $1.0 }) {
            let n = isNewMoon ? 1 : (result.last!.number + 1)
            result.append(LunarDay(number: n, start: t))
        }
        return result
    }

    public func day(_ date: Date) -> DayAstronomy {
        let b = dayBounds(date)
        let mid = noon(date)
        let elong = Astro.phaseAngle(at: mid)
        let event = principalPhase(on: date)
        let age = mid.timeIntervalSince(Astro.previousPhase(0, before: mid)) / 86400
        return DayAstronomy(
            dayStart: b.start,
            dayEnd: b.end,
            elongation: elong,
            illumination: Astro.illuminatedFraction(at: mid),
            phaseName: phaseName(elongation: elong, event: event),
            principalPhase: event,
            moon: Astro.crossings(.moon, from: b.start, to: b.end, at: place),
            sun: Astro.crossings(.sun, from: b.start, to: b.end, at: place),
            lunarDays: lunarDays(on: date),
            moonAge: age
        )
    }

    /// Новолуния, ограничивающие лунный месяц, в котором лежит date.
    public func lunarMonth(containing date: Date) -> (start: Date, end: Date) {
        let start = Astro.previousPhase(0, before: date)
        let end = Astro.nextPhase(0, after: start.addingTimeInterval(3600))
        return (start, end)
    }
}
