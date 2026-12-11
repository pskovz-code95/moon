import SwiftUI
import UIKit
import XCTest
@testable import Moon

/// Снимки экранов на iPhone SE, iPhone 17 и iPhone 16 Pro Max. В CI папка задаётся
/// через TEST_RUNNER_MOON_SNAPSHOT_DIR и выгружается как артефакт.
/// Время и место зафиксированы: Псков, Europe/Moscow, 4 декабря 2026, 10:30.
final class LayoutSnapshotTests: XCTestCase {
    typealias Screen = (name: String, width: CGFloat, height: CGFloat, scale: CGFloat, island: Bool)
    let screens: [Screen] = [
        ("iPhoneSE", 375, 667, 2, false),
        ("iPhone17", 402, 874, 3, true),
        ("iPhone16ProMax", 440, 956, 3, true),
    ]

    @MainActor
    private func makeState() -> (AppModel, AppSettings) {
        let defaults = UserDefaults(suiteName: "moon.snapshot.\(UUID().uuidString)")!
        let settings = AppSettings(defaults: defaults, usesLocation: false)
        settings.timeZoneMode = .manual
        settings.manualTimeZoneID = "Europe/Moscow"
        settings.placeMode = .city
        settings.cityID = Places.pskov.id
        let calendar = settings.moonCalendar.calendar
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 10, minute: 30))!
        let model = AppModel(now: now, calendar: calendar, frozenNow: true)
        return (model, settings)
    }

    @MainActor
    private func render<V: View>(_ view: V, _ screen: Screen) -> UIImage {
        let hosting = UIHostingController(rootView: view.environment(\.displayScale, screen.scale))
        hosting.overrideUserInterfaceStyle = .dark
        hosting.additionalSafeAreaInsets = UIEdgeInsets(
            top: screen.island ? 62 : 20, left: 0, bottom: screen.island ? 34 : 0, right: 0
        )
        let frame = CGRect(x: 0, y: 0, width: screen.width, height: screen.height)
        let window = UIWindow(frame: frame)
        window.rootViewController = hosting
        window.makeKeyAndVisible()
        hosting.view.frame = frame
        hosting.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        hosting.view.layoutIfNeeded()
        let format = UIGraphicsImageRendererFormat()
        format.scale = screen.scale
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: frame.size, format: format).image { _ in
            hosting.view.drawHierarchy(in: frame, afterScreenUpdates: true)
        }
        window.isHidden = true
        return image
    }

    @MainActor
    private func save(_ image: UIImage, _ name: String) throws {
        if let dir = ProcessInfo.processInfo.environment["MOON_SNAPSHOT_DIR"] {
            try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try image.pngData()?.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name + ".png"))
        }
        let a = XCTAttachment(image: image)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    @MainActor
    func testScreensOnAllPhones() throws {
        enum Kind: String, CaseIterable { case calendar, lunar, day, bigmoon, settings }
        for screen in screens {
            for kind in Kind.allCases {
                let (model, settings) = makeState()
                let calendar = settings.moonCalendar.calendar
                switch kind {
                case .calendar:
                    model.select(DayKey(year: 2026, month: 12, day: 3))
                case .lunar:
                    model.select(DayKey(year: 2026, month: 12, day: 11))
                    model.mode = .lunar
                case .day:
                    model.select(DayKey(year: 2026, month: 12, day: 4))
                    model.showingDay = true
                case .bigmoon:
                    model.select(DayKey(year: 2026, month: 12, day: 4))
                    model.showingDay = true
                    model.showingBigMoon = true
                case .settings:
                    break
                }
                XCTAssertEqual(model.today(calendar), DayKey(year: 2026, month: 12, day: 4))
                let image: UIImage
                if kind == .settings {
                    image = render(SettingsScreen().environment(model).environment(settings), screen)
                } else {
                    image = render(RootView().environment(model).environment(settings), screen)
                }
                XCTAssertEqual(image.size, CGSize(width: screen.width, height: screen.height))
                try save(image, "\(screen.name)-\(kind.rawValue)")
            }
        }
    }

    /// Смена пояса в настройках сдвигает «сегодня» и границы суток.
    @MainActor
    func testManualTimeZoneChangesToday() {
        let (model, settings) = makeState()
        // 4 декабря 10:30 МСК = 4 декабря 07:30 UTC.
        settings.manualTimeZoneID = "Pacific/Kiritimati" // UTC+14 → 4 декабря 21:30
        XCTAssertEqual(model.today(settings.moonCalendar.calendar).day, 4)
        settings.manualTimeZoneID = "Pacific/Pago_Pago" // UTC−11 → 3 декабря 20:30
        XCTAssertEqual(model.today(settings.moonCalendar.calendar).day, 3)
        settings.timeZoneMode = .system
        XCTAssertEqual(settings.timeZone.identifier, TimeZone.current.identifier)
    }

    @MainActor
    func testSettingsPersist() {
        let suite = "moon.persist.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let a = AppSettings(defaults: defaults, usesLocation: false)
        a.placeMode = .custom
        a.customLatitude = 59.93
        a.customLongitude = 30.33
        a.timeZoneMode = .manual
        a.manualTimeZoneID = "Asia/Yekaterinburg"
        let b = AppSettings(defaults: defaults, usesLocation: false)
        XCTAssertEqual(b.placeMode, .custom)
        XCTAssertEqual(b.place.point, GeoPoint(latitude: 59.93, longitude: 30.33))
        XCTAssertEqual(b.timeZone.identifier, "Asia/Yekaterinburg")
        XCTAssertEqual(AppSettings.parseCoordinate("57,8136"), 57.8136)
        XCTAssertFalse(AppSettings.validLatitude(91))
        XCTAssertTrue(AppSettings.validLongitude(-180))
        XCTAssertEqual(Places.all.first?.name, "Псков")
    }

    func testGeolocationFallsBackToPskov() {
        let defaults = UserDefaults(suiteName: "moon.geo.\(UUID().uuidString)")!
        let s = AppSettings(defaults: defaults, usesLocation: false)
        s.placeMode = .geolocation
        s.locationStatus = .denied
        XCTAssertEqual(s.place.point, GeoPoint.pskov)
        XCTAssertEqual(s.place.name, "Псков")
    }
}
