import SwiftUI

/// Экран «фаза»: циферблат на 24 часа вокруг Луны. Зелёная дуга — Луна над горизонтом,
/// оранжевая — Солнце над горизонтом (светлое время). Кружки — кульминации.
struct DayScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let cal = settings.moonCalendar
        let calendar = cal.calendar
        let fmt = RuFormat(timeZone: cal.timeZone)
        let noon = model.selected.noon(calendar)
        let info = cal.day(noon)
        let isToday = model.selected == model.today(calendar)
        let place = settings.place

        VStack(spacing: 0) {
            TopBar(
                leading: AnyView(BackButton(title: model.mode.title) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        model.showingBigMoon = false
                        model.showingDay = false
                    }
                }),
                title: "фаза",
                onPrevious: { step(-1, calendar) },
                onNext: { step(1, calendar) }
            )
            VStack(spacing: 2) {
                Text(fmt.longDate(noon))
                    .font(.headline)
                    .foregroundStyle(Theme.title)
                Text(info.phaseName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.title.opacity(0.9))
                Text(placeLine(place, cal.timeZone, noon))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("placeLine")
            }
            .padding(.top, 8)
            .padding(.horizontal, 12)

            GeometryReader { g in
                let side = min(g.size.width - 16, g.size.height - (model.showingBigMoon ? 8 : 0))
                ZStack {
                    if !model.showingBigMoon {
                        DialView(info: info, now: isToday ? model.now : nil)
                            .frame(width: side, height: side)
                            .transition(.opacity)
                    }
                    MoonView(elongation: info.elongation, earthshine: 0.3)
                        .frame(width: side * (model.showingBigMoon ? 0.98 : 0.66),
                               height: side * (model.showingBigMoon ? 0.98 : 0.66))
                        .contentShape(Circle())
                        .onTapGesture {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                                model.showingBigMoon.toggle()
                            }
                        }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityLabel(model.showingBigMoon ? "Показать циферблат" : "Показать Луну крупно")
                }
                .frame(width: g.size.width, height: g.size.height)
            }
            .layoutPriority(1)

            if !model.showingBigMoon {
                DayFacts(info: info, fmt: fmt)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 8)
                    .transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { v in
                    guard abs(v.translation.width) > abs(v.translation.height) * 1.5 else { return }
                    step(v.translation.width < 0 ? 1 : -1, calendar)
                }
        )
    }

    private func step(_ n: Int, _ calendar: Calendar) {
        model.select(model.selected.adding(days: n, calendar: calendar))
    }

    private func placeLine(_ place: ResolvedPlace, _ tz: TimeZone, _ date: Date) -> String {
        var s = place.name
        if let note = place.note { s += " (\(note))" }
        return s + " · " + TimeZoneNames.title(tz, at: date)
    }
}

/// Строки с временами под циферблатом.
struct DayFacts: View {
    let info: DayAstronomy
    let fmt: RuFormat

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            row(color: Theme.moonArc, title: "Луна",
                text: riseSet(info.moon, noRise: "восхода нет", noSet: "захода нет", always: "весь день над горизонтом", never: "весь день под горизонтом"))
            row(color: Theme.sunArc, title: "Солнце",
                text: riseSet(info.sun, noRise: "восхода нет", noSet: "захода нет", always: "полярный день", never: "полярная ночь"))
            row(color: .white.opacity(0.7), title: "Освещено",
                text: "\(RuWords.percent(info.illumination)) · возраст \(RuWords.days(info.moonAge))")
            row(color: .white.opacity(0.7), title: "Лунные сутки", text: lunarDaysText)
            if let ev = info.principalPhase {
                row(color: .white.opacity(0.7), title: ev.phase.title, text: "в \(fmt.time(ev.date))")
            }
        }
        .font(.footnote)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06)))
    }

    private var lunarDaysText: String {
        let days = info.lunarDays
        guard let first = days.first else { return "—" }
        var parts = ["\(RuWords.lunarDay(first.number))"]
        for d in days.dropFirst() {
            parts.append("\(RuWords.lunarDay(d.number)) с \(fmt.time(d.start))")
        }
        return parts.joined(separator: ", ")
    }

    private func riseSet(_ c: Astro.Crossings, noRise: String, noSet: String, always: String, never: String) -> String {
        if c.rises.isEmpty && c.sets.isEmpty {
            return c.aboveHorizon.isEmpty ? never : always
        }
        let rise = c.rises.isEmpty ? noRise : "восход " + c.rises.map { fmt.time($0) }.joined(separator: ", ")
        let set = c.sets.isEmpty ? noSet : "заход " + c.sets.map { fmt.time($0) }.joined(separator: ", ")
        return rise + " · " + set
    }

    private func row(color: Color, title: String, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title).foregroundStyle(.secondary)
            Spacer(minLength: 4)
            Text(text).foregroundStyle(.primary).multilineTextAlignment(.trailing)
        }
    }
}

/// Циферблат: 0 сверху, по часовой стрелке.
struct DialView: View {
    let info: DayAstronomy
    let now: Date?

    var body: some View {
        Canvas { ctx, size in
            let side = min(size.width, size.height)
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let R = side * 0.475
            let total = info.dayEnd.timeIntervalSince(info.dayStart)
            func angle(_ f: Double) -> Double { -Double.pi / 2 + 2 * Double.pi * f }
            func point(_ f: Double, _ r: Double) -> CGPoint {
                CGPoint(x: c.x + r * cos(angle(f)), y: c.y + r * sin(angle(f)))
            }
            func fraction(_ d: Date) -> Double { min(1, max(0, d.timeIntervalSince(info.dayStart) / total)) }
            func arc(_ f0: Double, _ f1: Double, _ r: Double) -> Path {
                var p = Path()
                let n = max(2, Int((f1 - f0) * 360))
                for i in 0...n {
                    let pt = point(f0 + (f1 - f0) * Double(i) / Double(n), r)
                    if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                }
                return p
            }

            // Кольцо
            let ringColor = Theme.ring
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R)),
                       with: .color(ringColor), lineWidth: max(1.5, side * 0.006))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R)),
                       with: .color(ringColor.opacity(0.25)), lineWidth: max(4, side * 0.02))

            // Часовые риски и подписи
            let fontSize = max(9, side * 0.034)
            for h in 0..<24 {
                let f = Double(h) / 24
                var tick = Path()
                tick.move(to: point(f, R))
                tick.addLine(to: point(f, R - side * 0.03))
                ctx.stroke(tick, with: .color(ringColor), lineWidth: max(1, side * 0.004))
                let label = Text("\(h)").font(.system(size: fontSize, weight: .semibold)).foregroundColor(ringColor)
                ctx.draw(label, at: point(f, R - side * 0.065), anchor: .center)
            }

            // Солнце над горизонтом — оранжевая дуга, Луна — зелёная.
            let sunR = R - side * 0.014
            let moonR = R - side * 0.03
            let w = max(2, side * 0.009)
            for iv in info.sun.aboveHorizon {
                ctx.stroke(arc(fraction(iv.lowerBound), fraction(iv.upperBound), sunR),
                           with: .color(Theme.sunArc), style: StrokeStyle(lineWidth: w, lineCap: .round))
            }
            for iv in info.moon.aboveHorizon {
                ctx.stroke(arc(fraction(iv.lowerBound), fraction(iv.upperBound), moonR),
                           with: .color(Theme.moonArc), style: StrokeStyle(lineWidth: w, lineCap: .round))
            }
            let dot = side * 0.011
            for t in info.sun.transits {
                let p = point(fraction(t), sunR)
                ctx.stroke(Path(ellipseIn: CGRect(x: p.x - dot, y: p.y - dot, width: 2 * dot, height: 2 * dot)),
                           with: .color(Theme.sunArc), lineWidth: max(1, side * 0.004))
            }
            for t in info.moon.transits {
                let p = point(fraction(t), moonR)
                ctx.stroke(Path(ellipseIn: CGRect(x: p.x - dot, y: p.y - dot, width: 2 * dot, height: 2 * dot)),
                           with: .color(Theme.moonArc), lineWidth: max(1, side * 0.004))
            }

            // Текущее время — белая стрелка у кольца.
            if let now, now >= info.dayStart, now < info.dayEnd {
                let f = fraction(now)
                var hand = Path()
                hand.move(to: point(f, R + side * 0.012))
                hand.addLine(to: point(f, R - side * 0.045))
                ctx.stroke(hand, with: .color(.white), style: StrokeStyle(lineWidth: max(2, side * 0.007), lineCap: .round))
            }
        }
        .accessibilityLabel("Циферблат суток")
    }
}
