import SwiftUI

/// Луна в нужной фазе: снимок NASA (полнолуние) и тень с мягким терминатором.
/// Неосвещённая часть чуть видна — как пепельный свет на референсе.
struct MoonView: View {
    /// Элонгация, градусы: 0 — новолуние, 180 — полнолуние.
    var elongation: Double
    /// Сколько текстуры просвечивает сквозь тень (пепельный свет).
    var earthshine: Double = 0.18

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Image("MoonDisc")
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(1, contentMode: .fit)
                MoonShadow(elongation: elongation)
                    .fill(Color(red: 0.01, green: 0.012, blue: 0.03).opacity(1 - earthshine))
                    .blur(radius: max(0.5, s * 0.012))
            }
            .frame(width: s, height: s)
            .clipShape(Circle())
            .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Тень на диске. Для растущей Луны тёмная часть слева от терминатора x = cos(E)·√(r²−y²),
/// для убывающей — зеркально (северное полушарие, север сверху).
struct MoonShadow: Shape {
    var elongation: Double

    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) / 2 * 1.04
        let cx = rect.midX, cy = rect.midY
        let e = elongation.truncatingRemainder(dividingBy: 360) + (elongation < 0 ? 360 : 0)
        let c = cos(e * .pi / 180)
        let waxing = e < 180
        var p = Path()
        let steps = 96
        for i in 0...steps {
            let y = -r + 2 * r * Double(i) / Double(steps)
            let w = (max(0, r * r - y * y)).squareRoot()
            let x = waxing ? -w : w
            let pt = CGPoint(x: cx + x, y: cy + y)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        for i in stride(from: steps, through: 0, by: -1) {
            let y = -r + 2 * r * Double(i) / Double(steps)
            let w = (max(0, r * r - y * y)).squareRoot()
            let x = waxing ? c * w : -c * w
            p.addLine(to: CGPoint(x: cx + x, y: cy + y))
        }
        p.closeSubpath()
        return p
    }
}

/// Значок главной фазы в углу клетки: ● полнолуние, ○ новолуние, половинки — четверти.
struct PhaseGlyph: View {
    var phase: PrincipalPhase
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Circle().stroke(Color.white, lineWidth: max(1, s * 0.12))
                switch phase {
                case .fullMoon: Circle().fill(Color.white)
                case .newMoon: EmptyView()
                case .firstQuarter: HalfDisc(rightHalf: true).fill(Color.white)
                case .lastQuarter: HalfDisc(rightHalf: false).fill(Color.white)
                }
            }
            .frame(width: s, height: s)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel(phase.title)
    }
}

struct HalfDisc: Shape {
    var rightHalf: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = min(rect.width, rect.height) / 2
        let c = CGPoint(x: rect.midX, y: rect.midY)
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        for i in 0...48 {
            let a = Double.pi / 2 - Double.pi * Double(i) / 48 // от верха до низа
            let x = c.x + (rightHalf ? 1 : -1) * r * cos(a)
            let y = c.y - r * sin(a)
            p.addLine(to: CGPoint(x: x, y: y))
        }
        p.closeSubpath()
        return p
    }
}
