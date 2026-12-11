import Foundation

/// Географическая точка: широта и долгота в градусах, восток и север положительные.
public struct GeoPoint: Equatable, Hashable, Codable, Sendable {
    public var latitude: Double
    public var longitude: Double
    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
    public static let pskov = GeoPoint(latitude: 57.8136, longitude: 28.3496)
}

/// Положение светила в эклиптических и экваториальных координатах (градусы, км).
public struct BodyPosition: Sendable {
    public var longitude: Double
    public var latitude: Double
    public var distanceKm: Double
    public var rightAscension: Double
    public var declination: Double
}

/// Формулы Ж. Миуса («Astronomical Algorithms», 2-е изд.): Солнце — гл. 25,
/// Луна — гл. 47, звёздное время — гл. 12, освещённость — гл. 48,
/// восход и заход — гл. 15 (через поиск перехода через h0).
public enum Astro {
    static let d2r = Double.pi / 180
    static let r2d = 180 / Double.pi
    public static let auKm = 149_597_870.7
    /// Средний синодический темп роста элонгации, °/сутки.
    static let elongationRate = 360.0 / 29.530588853

    @inline(__always) static func norm360(_ x: Double) -> Double {
        let r = x.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }
    @inline(__always) static func norm180(_ x: Double) -> Double {
        let r = norm360(x)
        return r > 180 ? r - 360 : r
    }
    @inline(__always) static func sind(_ x: Double) -> Double { sin(x * d2r) }
    @inline(__always) static func cosd(_ x: Double) -> Double { cos(x * d2r) }

    public static func julianDay(_ date: Date) -> Double {
        date.timeIntervalSince1970 / 86400 + 2_440_587.5
    }
    public static func date(julianDay jd: Double) -> Date {
        Date(timeIntervalSince1970: (jd - 2_440_587.5) * 86400)
    }

    /// ΔT = TT − UT в секундах (Espenak & Meeus, 2005–2050; для 2026 г. ≈ 69 с по IERS).
    static func deltaT(_ jd: Double) -> Double {
        let y = 2000 + (jd - 2_451_544.5) / 365.25
        let t = y - 2000
        if y >= 2005 && y < 2050 {
            // Многочлен NASA даёт на 2026 г. 75 с; поправка −6 с к наблюдённым значениям.
            return 62.92 + 0.32217 * t + 0.005589 * t * t - 6
        }
        let u = (y - 1820) / 100
        return -20 + 32 * u * u
    }

    struct Nutation {
        var dPsi: Double // градусы
        var epsilon: Double // истинный наклон эклиптики, градусы
        var omega: Double
    }

    static func nutation(_ T: Double) -> Nutation {
        let omega = norm360(125.04452 - 1934.136261 * T)
        let ls = 280.4665 + 36000.7698 * T
        let lm = 218.3165 + 481267.8813 * T
        let dPsi = (-17.20 * sind(omega) - 1.32 * sind(2 * ls) - 0.23 * sind(2 * lm) + 0.21 * sind(2 * omega)) / 3600
        let dEps = (9.20 * cosd(omega) + 0.57 * cosd(2 * ls) + 0.10 * cosd(2 * lm) - 0.09 * cosd(2 * omega)) / 3600
        let eps0 = 23.0 + 26.0 / 60 + 21.448 / 3600 - (46.8150 * T + 0.00059 * T * T - 0.001813 * T * T * T) / 3600
        return Nutation(dPsi: dPsi, epsilon: eps0 + dEps, omega: omega)
    }

    static func equatorial(lon: Double, lat: Double, eps: Double) -> (ra: Double, dec: Double) {
        let ra = atan2(sind(lon) * cosd(eps) - tan(lat * d2r) * sind(eps), cosd(lon)) * r2d
        let dec = asin(sind(lat) * cosd(eps) + cosd(lat) * sind(eps) * sind(lon)) * r2d
        return (norm360(ra), dec)
    }

    /// Видимое положение Солнца (гл. 25, точность ~0,01°).
    public static func sun(jdUT: Double) -> BodyPosition {
        let jde = jdUT + deltaT(jdUT) / 86400
        let T = (jde - 2_451_545.0) / 36525
        let L0 = 280.46646 + 36000.76983 * T + 0.0003032 * T * T
        let M = 357.52911 + 35999.05029 * T - 0.0001537 * T * T
        let e = 0.016708634 - 0.000042037 * T - 0.0000001267 * T * T
        let C = (1.914602 - 0.004817 * T - 0.000014 * T * T) * sind(M)
            + (0.019993 - 0.000101 * T) * sind(2 * M)
            + 0.000289 * sind(3 * M)
        let trueLon = L0 + C
        let nu = M + C
        let R = 1.000001018 * (1 - e * e) / (1 + e * cosd(nu))
        let n = nutation(T)
        let lon = norm360(trueLon + n.dPsi - 0.00569)
        let eq = equatorial(lon: lon, lat: 0, eps: n.epsilon)
        return BodyPosition(longitude: lon, latitude: 0, distanceKm: R * auKm,
                            rightAscension: eq.ra, declination: eq.dec)
    }

    /// Видимое геоцентрическое положение Луны (гл. 47, полные таблицы 47.A/47.B).
    public static func moon(jdUT: Double) -> BodyPosition {
        let jde = jdUT + deltaT(jdUT) / 86400
        let T = (jde - 2_451_545.0) / 36525
        let T2 = T * T, T3 = T2 * T, T4 = T3 * T
        let Lp = 218.3164477 + 481267.88123421 * T - 0.0015786 * T2 + T3 / 538841 - T4 / 65_194_000
        let D = 297.8501921 + 445267.1114034 * T - 0.0018819 * T2 + T3 / 545868 - T4 / 113_065_000
        let M = 357.5291092 + 35999.0502909 * T - 0.0001536 * T2 + T3 / 24_490_000
        let Mp = 134.9633964 + 477198.8675055 * T + 0.0087414 * T2 + T3 / 69699 - T4 / 14_712_000
        let F = 93.2720950 + 483202.0175233 * T - 0.0036539 * T2 - T3 / 3_526_000 + T4 / 863_310_000
        let A1 = 119.75 + 131.849 * T
        let A2 = 53.09 + 479264.290 * T
        let A3 = 313.45 + 481266.484 * T
        let E = 1 - 0.002516 * T - 0.0000074 * T2
        var sl = 0.0, sr = 0.0, sb = 0.0
        for t in MoonTerms.longitudeDistance {
            let arg = t.0 * D + t.1 * M + t.2 * Mp + t.3 * F
            let f = abs(t.1) == 1 ? E : (abs(t.1) == 2 ? E * E : 1)
            sl += t.4 * f * sind(arg)
            sr += t.5 * f * cosd(arg)
        }
        for t in MoonTerms.latitude {
            let arg = t.0 * D + t.1 * M + t.2 * Mp + t.3 * F
            let f = abs(t.1) == 1 ? E : (abs(t.1) == 2 ? E * E : 1)
            sb += t.4 * f * sind(arg)
        }
        sl += 3958 * sind(A1) + 1962 * sind(Lp - F) + 318 * sind(A2)
        sb += -2235 * sind(Lp) + 382 * sind(A3) + 175 * sind(A1 - F) + 175 * sind(A1 + F)
            + 127 * sind(Lp - Mp) - 115 * sind(Lp + Mp)
        let n = nutation(T)
        let lon = norm360(Lp + sl / 1_000_000 + n.dPsi)
        let lat = sb / 1_000_000
        let dist = 385_000.56 + sr / 1000
        let eq = equatorial(lon: lon, lat: lat, eps: n.epsilon)
        return BodyPosition(longitude: lon, latitude: lat, distanceKm: dist,
                            rightAscension: eq.ra, declination: eq.dec)
    }

    /// Среднее звёздное время в Гринвиче, градусы (гл. 12).
    public static func greenwichSiderealTime(jdUT: Double) -> Double {
        let T = (jdUT - 2_451_545.0) / 36525
        return norm360(280.46061837 + 360.98564736629 * (jdUT - 2_451_545.0)
                       + 0.000387933 * T * T - T * T * T / 38_710_000)
    }

    /// Высота над горизонтом (геоцентрическая) и часовой угол, градусы.
    static func horizontal(_ p: BodyPosition, jdUT: Double, at place: GeoPoint) -> (altitude: Double, hourAngle: Double) {
        let H = norm180(greenwichSiderealTime(jdUT: jdUT) + place.longitude - p.rightAscension)
        let sinH = sind(place.latitude) * sind(p.declination) + cosd(place.latitude) * cosd(p.declination) * cosd(H)
        return (asin(max(-1, min(1, sinH))) * r2d, H)
    }

    public enum Body: Sendable { case sun, moon }

    static func position(_ body: Body, jdUT: Double) -> BodyPosition {
        body == .sun ? sun(jdUT: jdUT) : moon(jdUT: jdUT)
    }

    /// Высота центра относительно h0 восхода: Солнце −0°50′, Луна 0,7275π − 0°34′ (гл. 15).
    static func altitudeAboveRiseLevel(_ body: Body, jdUT: Double, at place: GeoPoint) -> (Double, Double) {
        let p = position(body, jdUT: jdUT)
        let h = horizontal(p, jdUT: jdUT, at: place)
        let h0: Double
        switch body {
        case .sun: h0 = -0.8333
        case .moon:
            let parallax = asin(6378.14 / p.distanceKm) * r2d
            h0 = 0.7275 * parallax - 0.5667
        }
        return (h.altitude - h0, h.hourAngle)
    }

    // MARK: - Фаза

    /// Элонгация Луны по долготе (0 — новолуние, 90 — первая четверть, 180 — полнолуние, 270 — последняя четверть).
    public static func phaseAngle(at date: Date) -> Double {
        let jd = julianDay(date)
        return norm360(moon(jdUT: jd).longitude - sun(jdUT: jd).longitude)
    }

    /// Освещённая доля диска, 0…1 (гл. 48).
    public static func illuminatedFraction(at date: Date) -> Double {
        let jd = julianDay(date)
        let m = moon(jdUT: jd), s = sun(jdUT: jd)
        let cosPsi = cosd(m.latitude) * cosd(m.longitude - s.longitude)
        let psi = acos(max(-1, min(1, cosPsi)))
        let i = atan2(s.distanceKm * sin(psi), m.distanceKm - s.distanceKm * cos(psi))
        return (1 + cos(i)) / 2
    }

    /// Момент, когда элонгация равна target, ближайший к guess.
    static func refinePhase(_ target: Double, near guess: Date) -> Date {
        var t = guess
        for _ in 0..<8 {
            let diff = norm180(phaseAngle(at: t) - target)
            t = t.addingTimeInterval(-diff / elongationRate * 86400)
            if abs(diff) < 1e-6 { break }
        }
        return t
    }

    /// Ближайшая главная фаза target после (или до) указанного момента.
    public static func nextPhase(_ target: Double, after date: Date) -> Date {
        let ahead = norm360(target - phaseAngle(at: date))
        var t = refinePhase(target, near: date.addingTimeInterval(ahead / elongationRate * 86400))
        if t <= date { t = refinePhase(target, near: t.addingTimeInterval(29.53 * 86400)) }
        return t
    }

    public static func previousPhase(_ target: Double, before date: Date) -> Date {
        let behind = norm360(phaseAngle(at: date) - target)
        var t = refinePhase(target, near: date.addingTimeInterval(-behind / elongationRate * 86400))
        if t > date { t = refinePhase(target, near: t.addingTimeInterval(-29.53 * 86400)) }
        return t
    }

    // MARK: - Восход, заход, кульминация

    public struct Crossings: Sendable {
        public var rises: [Date] = []
        public var sets: [Date] = []
        public var transits: [Date] = []
        /// Интервалы над горизонтом внутри [start, end).
        public var aboveHorizon: [ClosedRange<Date>] = []
    }

    /// Ищет восходы, заходы и верхние кульминации на отрезке [start, end) с шагом 10 минут
    /// и уточняет бисекцией до секунды. Дни без восхода или захода дают пустые массивы,
    /// полярный день и ночь — один интервал на весь отрезок или ни одного.
    public static func crossings(_ body: Body, from start: Date, to end: Date, at place: GeoPoint) -> Crossings {
        let step = 600.0
        let total = end.timeIntervalSince(start)
        let n = max(1, Int((total / step).rounded(.up)))
        var times: [Date] = []
        var alts: [Double] = []
        var hours: [Double] = []
        for i in 0...n {
            let t = i == n ? end : start.addingTimeInterval(Double(i) * step)
            let v = altitudeAboveRiseLevel(body, jdUT: julianDay(t), at: place)
            times.append(t); alts.append(v.0); hours.append(v.1)
        }
        var out = Crossings()
        var upSince: Date? = alts[0] > 0 ? start : nil
        for i in 0..<n {
            let a0 = alts[i], a1 = alts[i + 1]
            if (a0 <= 0) != (a1 <= 0) {
                let t = bisect(times[i], times[i + 1], { altitudeAboveRiseLevel(body, jdUT: julianDay($0), at: place).0 > 0 }, rising: a1 > 0)
                if a1 > 0 {
                    out.rises.append(t)
                    upSince = t
                } else {
                    out.sets.append(t)
                    if let s = upSince { out.aboveHorizon.append(s...t) }
                    upSince = nil
                }
            }
            let h0 = hours[i], h1 = hours[i + 1]
            if h0 < 0 && h1 >= 0 && h1 - h0 < 90 {
                let t = bisect(times[i], times[i + 1], { altitudeAboveRiseLevel(body, jdUT: julianDay($0), at: place).1 >= 0 }, rising: true)
                out.transits.append(t)
            }
        }
        if let s = upSince, s < end { out.aboveHorizon.append(s...end) }
        return out
    }

    /// Бисекция: predicate(lo) != predicate(hi). rising — предикат становится истинным.
    static func bisect(_ a: Date, _ b: Date, _ predicate: (Date) -> Bool, rising: Bool) -> Date {
        var lo = a, hi = b
        for _ in 0..<12 {
            let mid = Date(timeIntervalSince1970: (lo.timeIntervalSince1970 + hi.timeIntervalSince1970) / 2)
            if predicate(mid) == rising { hi = mid } else { lo = mid }
        }
        return Date(timeIntervalSince1970: (lo.timeIntervalSince1970 + hi.timeIntervalSince1970) / 2)
    }
}
