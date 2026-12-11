import CoreLocation
import Foundation
import Observation

/// Место, для которого считаем: название для экрана и координаты.
struct ResolvedPlace: Equatable {
    var name: String
    var point: GeoPoint
    /// Пояснение, например «нет доступа к геолокации».
    var note: String?
}

/// Настройки «Часовой пояс» и «Место». Хранятся в UserDefaults.
@Observable
final class AppSettings {
    enum TimeZoneMode: String, CaseIterable { case system, manual }
    enum PlaceMode: String, CaseIterable { case geolocation, city, custom }
    enum LocationStatus { case unknown, waiting, authorized, denied, failed }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var locationProvider: LocationProvider?
    @ObservationIgnored private let usesLocation: Bool

    var timeZoneMode: TimeZoneMode { didSet { save() } }
    var manualTimeZoneID: String { didSet { save() } }
    var placeMode: PlaceMode {
        didSet {
            save()
            updateLocationTracking()
        }
    }
    var cityID: String { didSet { save() } }
    var customLatitude: Double { didSet { save() } }
    var customLongitude: Double { didSet { save() } }

    /// Растёт, когда меняется системный часовой пояс: представления пересчитываются.
    var systemTimeZoneRevision = 0
    var deviceLocation: GeoPoint? {
        didSet {
            if let p = deviceLocation {
                defaults.set(p.latitude, forKey: Keys.lastLat)
                defaults.set(p.longitude, forKey: Keys.lastLon)
            }
        }
    }
    var locationStatus: LocationStatus = .unknown

    private enum Keys {
        static let tzMode = "settings.timeZoneMode"
        static let tzID = "settings.timeZoneID"
        static let placeMode = "settings.placeMode"
        static let cityID = "settings.cityID"
        static let lat = "settings.customLatitude"
        static let lon = "settings.customLongitude"
        static let lastLat = "settings.lastDeviceLatitude"
        static let lastLon = "settings.lastDeviceLongitude"
    }

    /// usesLocation = false — для тестов и снимков: геолокацию не трогаем.
    init(defaults: UserDefaults = .standard, usesLocation: Bool = true) {
        self.defaults = defaults
        self.usesLocation = usesLocation
        timeZoneMode = TimeZoneMode(rawValue: defaults.string(forKey: Keys.tzMode) ?? "") ?? .system
        manualTimeZoneID = defaults.string(forKey: Keys.tzID) ?? TimeZone.current.identifier
        placeMode = PlaceMode(rawValue: defaults.string(forKey: Keys.placeMode) ?? "") ?? .geolocation
        cityID = defaults.string(forKey: Keys.cityID) ?? Places.pskov.id
        customLatitude = defaults.object(forKey: Keys.lat) as? Double ?? Places.pskov.latitude
        customLongitude = defaults.object(forKey: Keys.lon) as? Double ?? Places.pskov.longitude
        if let lat = defaults.object(forKey: Keys.lastLat) as? Double,
           let lon = defaults.object(forKey: Keys.lastLon) as? Double {
            deviceLocation = GeoPoint(latitude: lat, longitude: lon)
        }
        updateLocationTracking()
    }

    private func save() {
        defaults.set(timeZoneMode.rawValue, forKey: Keys.tzMode)
        defaults.set(manualTimeZoneID, forKey: Keys.tzID)
        defaults.set(placeMode.rawValue, forKey: Keys.placeMode)
        defaults.set(cityID, forKey: Keys.cityID)
        defaults.set(customLatitude, forKey: Keys.lat)
        defaults.set(customLongitude, forKey: Keys.lon)
    }

    // MARK: Часовой пояс

    /// Пояс для всех расчётов: системный или выбранный.
    var timeZone: TimeZone {
        _ = systemTimeZoneRevision
        if timeZoneMode == .manual, let tz = TimeZone(identifier: manualTimeZoneID) { return tz }
        return TimeZone.current
    }

    func systemTimeZoneDidChange() {
        NSTimeZone.resetSystemTimeZone()
        systemTimeZoneRevision += 1
    }

    // MARK: Место

    var place: ResolvedPlace {
        switch placeMode {
        case .city:
            let c = Places.city(id: cityID) ?? Places.pskov
            return ResolvedPlace(name: c.name, point: c.point)
        case .custom:
            let p = GeoPoint(latitude: customLatitude, longitude: customLongitude)
            return ResolvedPlace(name: Places.coordinateText(p), point: p)
        case .geolocation:
            if locationStatus == .denied {
                return ResolvedPlace(name: Places.pskov.name, point: Places.pskov.point,
                                     note: "нет доступа к геолокации")
            }
            if let p = deviceLocation {
                let (city, km) = Places.nearest(to: p)
                let name = km < 30 ? city.name : Places.coordinateText(p)
                return ResolvedPlace(name: name, point: p, note: "по геолокации")
            }
            return ResolvedPlace(name: Places.pskov.name, point: Places.pskov.point,
                                 note: locationStatus == .failed ? "геолокация не ответила" : "жду геолокацию")
        }
    }

    var moonCalendar: MoonCalendar { MoonCalendar(timeZone: timeZone, place: place.point) }

    static func validLatitude(_ x: Double) -> Bool { x.isFinite && x >= -90 && x <= 90 }
    static func validLongitude(_ x: Double) -> Bool { x.isFinite && x >= -180 && x <= 180 }

    /// «57,81» и «57.81» оба годятся.
    static func parseCoordinate(_ text: String) -> Double? {
        let t = text.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "−", with: "-")
        guard !t.isEmpty else { return nil }
        return Double(t)
    }

    // MARK: Геолокация

    func updateLocationTracking() {
        guard usesLocation else { return }
        if placeMode == .geolocation {
            if locationProvider == nil {
                locationProvider = LocationProvider { [weak self] event in self?.handle(event) }
            }
            locationProvider?.start()
        }
    }

    func refreshLocation() {
        if placeMode == .geolocation { locationProvider?.start() }
    }

    private func handle(_ event: LocationProvider.Event) {
        switch event {
        case .waiting: if locationStatus != .authorized { locationStatus = .waiting }
        case .denied: locationStatus = .denied
        case .failed: if deviceLocation == nil { locationStatus = .failed }
        case .location(let p):
            locationStatus = .authorized
            if let old = deviceLocation, Places.distanceKm(old, p) < 1 { return }
            deviceLocation = p
        }
    }
}

/// Тонкая обёртка над CLLocationManager: один запрос «при использовании», точность до километра.
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    enum Event { case waiting, denied, failed, location(GeoPoint) }

    private let manager = CLLocationManager()
    private let onEvent: (Event) -> Void

    init(onEvent: @escaping (Event) -> Void) {
        self.onEvent = onEvent
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            onEvent(.waiting)
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            onEvent(.denied)
        default:
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        DispatchQueue.main.async {
            switch status {
            case .denied, .restricted: self.onEvent(.denied)
            case .notDetermined: break
            default: manager.requestLocation()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        let p = GeoPoint(latitude: c.latitude, longitude: c.longitude)
        DispatchQueue.main.async { self.onEvent(.location(p)) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { self.onEvent(.failed) }
    }
}
