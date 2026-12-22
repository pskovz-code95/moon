import SwiftUI

/// Одна клетка календаря.
struct CalendarCellData: Identifiable {
    let id: Int
    let day: DayKey
    let number: String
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
                title: "Календарь",
                onPrevious: { page(-1, cal) },
                onNext: { page(1, cal) }
            )
            header(fmt.monthTitle(model.shownMonth.noon(calendar)))
            grid(gregorianCells(cal), rows: 6, today: today)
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

    private func header(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(.white)
            .padding(.vertical, 6)
            .accessibilityAddTraits(.isHeader)
    }

    private func grid(_ cells: [CalendarCellData], rows: Int, today: DayKey) -> some View {
        GeometryReader { g in
            let spacing: CGFloat = 3
            let headerH: CGFloat = 18
            let w = (g.size.width - spacing * 8) / 7
            let h = (g.size.height - headerH - spacing * CGFloat(rows + 1)) / CGFloat(rows)
            VStack(spacing: spacing) {
                HStack(spacing: spacing) {
                    ForEach(Array(RuWords.weekdays.enumerated()), id: \.offset) { i, d in
                        Text(d)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(i >= 5 ? Color(red: 1, green: 0.55, blue: 0.5) : Color.white.opacity(0.6))
                            .frame(width: w, height: headerH)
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
            model.shownMonth = model.shownMonth.addingMonths(n, calendar: calendar)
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
                id: i, day: d, number: "\(d.day)",
                elongation: Astro.phaseAngle(at: noon),
                phase: cal.principalPhase(on: noon)?.phase,
                inCurrentMonth: d.month == m.month
            )
        }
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
                    Text(data.number)
                        .font(.system(size: max(11, min(w * 0.36, h * 0.24)), weight: .bold))
                        .foregroundStyle(data.inCurrentMonth ? Color.white : Color.white.opacity(0.32))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .padding(.horizontal, max(3, w * 0.07))
                .padding(.top, 1)
                MoonView(elongation: data.elongation, earthshine: 0.16, isThumbnail: true)
                    .frame(width: moon, height: moon)
                    .opacity(data.inCurrentMonth ? 1 : 0.55)
                    .position(x: w / 2, y: h - moon / 2 - max(5, h * 0.085))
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
