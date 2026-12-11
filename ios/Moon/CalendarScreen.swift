import SwiftUI

/// Одна клетка календаря.
struct CalendarCellData: Identifiable {
    let id: Int
    let day: DayKey
    let number: String
    let caption: String?
    let elongation: Double
    let phase: PrincipalPhase?
    let inCurrentMonth: Bool
}

struct CalendarScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let cal = settings.moonCalendar
        let calendar = cal.calendar
        let fmt = RuFormat(timeZone: cal.timeZone)
        let lunar = model.mode == .lunar
        let today = model.today(calendar)

        VStack(spacing: 0) {
            TopBar(
                leading: AnyView(
                    BarIconButton(systemName: "calendar", label: "Выбрать дату") {
                        model.showingDatePicker = true
                    }
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color(white: 0.3)))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.white.opacity(0.18)))
                ),
                title: model.mode.title,
                onPrevious: { page(-1, cal) },
                onNext: { page(1, cal) }
            )
            if lunar {
                let data = lunarCells(cal, fmt)
                header(data.title, subtitle: data.subtitle)
                grid(data.cells, rows: max(4, Int((Double(data.cells.count) / 7).rounded(.up))), today: today, weekdays: nil)
            } else {
                let cells = gregorianCells(cal)
                header(fmt.monthTitle(model.shownMonth.noon(calendar)), subtitle: nil)
                grid(cells, rows: 6, today: today, weekdays: RuWords.weekdays)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { v in
                    guard abs(v.translation.width) > abs(v.translation.height) * 1.5 else { return }
                    page(v.translation.width < 0 ? 1 : -1, cal)
                }
        )
    }

    private func header(_ title: String, subtitle: String?) -> some View {
        VStack(spacing: 1) {
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
        .accessibilityAddTraits(.isHeader)
    }

    private func grid(_ cells: [CalendarCellData], rows: Int, today: DayKey, weekdays: [String]?) -> some View {
        GeometryReader { g in
            let spacing: CGFloat = 3
            let headerH: CGFloat = weekdays == nil ? 0 : 18
            let w = (g.size.width - spacing * 8) / 7
            let h = (g.size.height - headerH - spacing * CGFloat(rows + 1)) / CGFloat(rows)
            VStack(spacing: spacing) {
                if let weekdays {
                    HStack(spacing: spacing) {
                        ForEach(Array(weekdays.enumerated()), id: \.offset) { i, d in
                            Text(d)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(i >= 5 ? Color(red: 1, green: 0.55, blue: 0.5) : Color.white.opacity(0.6))
                                .frame(width: w, height: headerH)
                        }
                    }
                }
                ForEach(0..<rows, id: \.self) { r in
                    HStack(spacing: spacing) {
                        ForEach(0..<7, id: \.self) { c in
                            let i = r * 7 + c
                            if i < cells.count {
                                let cell = cells[i]
                                DayCell(data: cell, selected: cell.day == model.selected, isToday: cell.day == today)
                                    .frame(width: w, height: max(10, h))
                                    .onTapGesture { open(cell.day) }
                            } else {
                                Color.clear.frame(width: w, height: max(10, h))
                            }
                        }
                    }
                }
            }
            .padding(spacing)
            .frame(width: g.size.width, height: g.size.height, alignment: .top)
        }
    }

    private func open(_ day: DayKey) {
        withAnimation(.easeInOut(duration: 0.25)) {
            model.select(day)
            model.showingBigMoon = false
            model.showingDay = true
        }
    }

    private func page(_ n: Int, _ cal: MoonCalendar) {
        let calendar = cal.calendar
        withAnimation(.easeInOut(duration: 0.2)) {
            if model.mode == .lunar {
                model.lunarAnchor = model.lunarAnchor.adding(days: n * 30, calendar: calendar)
            } else {
                model.shownMonth = model.shownMonth.addingMonths(n, calendar: calendar)
            }
        }
    }

    /// 6 недель с понедельника, соседние месяцы приглушены.
    private func gregorianCells(_ cal: MoonCalendar) -> [CalendarCellData] {
        let calendar = cal.calendar
        let m = model.shownMonth
        let first = DayKey(year: m.year, month: m.month, day: 1)
        let weekday = calendar.component(.weekday, from: first.noon(calendar)) // 1 = вс
        let offset = (weekday + 5) % 7
        let start = first.adding(days: -offset, calendar: calendar)
        return (0..<42).map { i in
            let d = start.adding(days: i, calendar: calendar)
            let noon = d.noon(calendar)
            return CalendarCellData(
                id: i, day: d, number: "\(d.day)", caption: nil,
                elongation: Astro.phaseAngle(at: noon),
                phase: cal.principalPhase(on: noon)?.phase,
                inCurrentMonth: d.month == m.month
            )
        }
    }

    /// Лунный месяц от новолуния до новолуния: крупно номер лунных суток в полдень, мелко дата.
    private func lunarCells(_ cal: MoonCalendar, _ fmt: RuFormat) -> (title: String, subtitle: String, cells: [CalendarCellData]) {
        let calendar = cal.calendar
        let month = cal.lunarMonth(containing: model.lunarAnchor.noon(calendar))
        let firstDay = DayKey(month.start, calendar: calendar)
        let lastDay = DayKey(month.end, calendar: calendar)
        let rises = Astro.crossings(.moon, from: month.start, to: month.end.addingTimeInterval(86400), at: cal.place).rises
        var cells: [CalendarCellData] = []
        var d = firstDay
        var i = 0
        while d <= lastDay && i < 32 {
            let noon = d.noon(calendar)
            var number: Int
            if noon < month.start {
                number = cal.lunarDay(at: noon).number
            } else if noon >= month.end {
                number = 1 + rises.filter { $0 > month.end && $0 <= noon }.count
            } else {
                number = 1 + rises.filter { $0 > month.start && $0 <= noon }.count
            }
            cells.append(CalendarCellData(
                id: i, day: d, number: "\(number)", caption: fmt.shortDate(noon),
                elongation: Astro.phaseAngle(at: noon),
                phase: cal.principalPhase(on: noon)?.phase,
                inCurrentMonth: noon >= month.start && noon < month.end
            ))
            d = d.adding(days: 1, calendar: calendar)
            i += 1
        }
        let subtitle = "\(fmt.dayMonthYear(month.start)) — \(fmt.dayMonthYear(month.end)), новолуние в \(fmt.time(month.start))"
        return ("Лунный месяц", subtitle, cells)
    }
}

struct DayCell: View {
    let data: CalendarCellData
    let selected: Bool
    let isToday: Bool

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let moon = min(w * 0.9, h * 0.66)
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: min(10, w * 0.14))
                    .fill(selected ? Theme.selectedCell : Theme.cell)
                if isToday && !selected {
                    RoundedRectangle(cornerRadius: min(10, w * 0.14))
                        .stroke(Theme.moonArc, lineWidth: 1.5)
                }
                HStack(alignment: .top, spacing: 0) {
                    if let phase = data.phase {
                        PhaseGlyph(phase: phase)
                            .frame(width: max(7, w * 0.17), height: max(7, w * 0.17))
                            .padding(.top, 3)
                    }
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(data.number)
                            .font(.system(size: max(11, min(w * 0.36, h * 0.24)), weight: .bold))
                        if let caption = data.caption {
                            Text(caption)
                                .font(.system(size: max(7, min(w * 0.17, 11)), weight: .medium))
                                .opacity(0.75)
                        }
                    }
                    .foregroundStyle(data.inCurrentMonth ? Color.white : Color.white.opacity(0.32))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                }
                .padding(.horizontal, max(3, w * 0.07))
                .padding(.top, 1)
                MoonView(elongation: data.elongation, earthshine: 0.14)
                    .frame(width: moon, height: moon)
                    .opacity(data.inCurrentMonth ? 1 : 0.55)
                    .position(x: w / 2, y: h - moon / 2 - max(2, h * 0.04))
            }
            .frame(width: w, height: h)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private var accessibility: String {
        var s = "\(data.day.day).\(data.day.month).\(data.day.year)"
        if let p = data.phase { s += ", " + p.title }
        return s
    }
}

/// Колёса «число / месяц / год», как в Lúan.
struct DatePickerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()

    var body: some View {
        let calendar = settings.moonCalendar.calendar
        VStack(spacing: 0) {
            HStack {
                Button("Отменить") { dismiss() }
                Spacer()
                Button("Сегодня") { date = model.now }
                Spacer()
                Button("Готово") {
                    model.select(DayKey(date, calendar: calendar))
                    dismiss()
                }
                .fontWeight(.bold)
            }
            .padding()
            DatePicker("Дата", selection: $date, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "ru_RU"))
                .environment(\.timeZone, calendar.timeZone)
                .environment(\.calendar, calendar)
            Spacer(minLength: 0)
        }
        .onAppear { date = model.selected.noon(calendar) }
        .preferredColorScheme(.dark)
    }
}
