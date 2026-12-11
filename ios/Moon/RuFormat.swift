import Foundation

/// Форматирование дат по-русски в выбранном часовом поясе.
struct RuFormat {
    let timeZone: TimeZone

    private static var cache: [String: DateFormatter] = [:]
    private static let lock = NSLock()

    private func formatter(_ pattern: String) -> DateFormatter {
        let key = pattern + "|" + timeZone.identifier
        RuFormat.lock.lock(); defer { RuFormat.lock.unlock() }
        if let f = RuFormat.cache[key] { return f }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.timeZone = timeZone
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = pattern
        RuFormat.cache[key] = f
        return f
    }

    func time(_ date: Date?) -> String {
        guard let date else { return "—" }
        return formatter("HH:mm").string(from: date)
    }

    /// «4 декабря 2026 г. (пт)»
    func longDate(_ date: Date) -> String {
        formatter("d MMMM y 'г.' '('EEEEEE')'").string(from: date)
    }

    /// «Декабрь 2026»
    func monthTitle(_ date: Date) -> String {
        let s = formatter("LLLL y").string(from: date)
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    /// «9 дек.»
    func shortDate(_ date: Date) -> String {
        formatter("d MMM").string(from: date)
    }

    /// «9 декабря»
    func dayMonth(_ date: Date) -> String {
        formatter("d MMMM").string(from: date)
    }

    func dayMonthYear(_ date: Date) -> String {
        formatter("d MMMM y").string(from: date)
    }
}

enum RuWords {
    /// «24-е лунные сутки»
    static func lunarDay(_ n: Int) -> String { "\(n)-е" }

    static func days(_ x: Double) -> String {
        String(format: "%.1f", x).replacingOccurrences(of: ".", with: ",") + " сут."
    }

    static func percent(_ x: Double) -> String { "\(Int((x * 100).rounded()))%" }

    static let weekdays = ["пн", "вт", "ср", "чт", "пт", "сб", "вс"]
}
