import SwiftUI
import UIKit

/// «Настройки»: часовой пояс и место. Всё хранится в UserDefaults.
struct SettingsScreen: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section {
                    Picker("Часовой пояс", selection: $settings.timeZoneMode) {
                        Text("Системный").tag(AppSettings.TimeZoneMode.system)
                        Text("Выбрать").tag(AppSettings.TimeZoneMode.manual)
                    }
                    .pickerStyle(.segmented)
                    if settings.timeZoneMode == .manual {
                        NavigationLink {
                            TimeZoneList()
                        } label: {
                            LabeledContent("Пояс", value: TimeZoneNames.title(settings.timeZone, at: model.now))
                        }
                    } else {
                        LabeledContent("Сейчас", value: TimeZoneNames.title(TimeZone.current, at: model.now))
                    }
                } header: {
                    Text("Часовой пояс")
                } footer: {
                    Text("По этому поясу считаются циферблат, восход и заход, границы суток и «сегодня». «Системный» следует за настройкой iPhone.")
                }

                Section {
                    Picker("Место", selection: $settings.placeMode) {
                        Text("По геолокации").tag(AppSettings.PlaceMode.geolocation)
                        Text("Выбрать город").tag(AppSettings.PlaceMode.city)
                        Text("Свои координаты").tag(AppSettings.PlaceMode.custom)
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()

                    switch settings.placeMode {
                    case .geolocation:
                        GeolocationStatus()
                    case .city:
                        NavigationLink {
                            CityList()
                        } label: {
                            LabeledContent("Город", value: (Places.city(id: settings.cityID) ?? Places.pskov).name)
                        }
                    case .custom:
                        CustomCoordinates()
                    }
                } header: {
                    Text("Место")
                } footer: {
                    Text("Сейчас: \(settings.place.name) — \(Places.coordinateText(settings.place.point)). Расчёты идут на телефоне, интернет не нужен.")
                }

                Section("О приложении") {
                    LabeledContent("Версия", value: appVersion)
                    Text("Снимок Луны: NASA Scientific Visualization Studio, CGI Moon Kit (данные LRO LROC). Расчёты по книге Ж. Миуса «Астрономические алгоритмы».")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        return b.isEmpty ? v : "\(v) (\(b))"
    }
}

struct GeolocationStatus: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        switch settings.locationStatus {
        case .denied:
            VStack(alignment: .leading, spacing: 6) {
                Text("Нет доступа к геолокации, считаю для Пскова.")
                Button("Открыть настройки iOS") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
        case .authorized:
            LabeledContent("Найдено", value: settings.place.name)
        case .failed:
            Text(settings.deviceLocation == nil ? "Геолокация не ответила, пока считаю для Пскова." : "Беру последнее известное место.")
        case .unknown, .waiting:
            Text(settings.deviceLocation == nil ? "Жду разрешения и координаты. Пока — Псков." : "Последнее известное место: \(settings.place.name)")
        }
    }
}

struct CustomCoordinates: View {
    @Environment(AppSettings.self) private var settings
    @State private var latText = ""
    @State private var lonText = ""
    @State private var saved = false

    var body: some View {
        let lat = AppSettings.parseCoordinate(latText)
        let lon = AppSettings.parseCoordinate(lonText)
        let latOK = lat.map(AppSettings.validLatitude) ?? false
        let lonOK = lon.map(AppSettings.validLongitude) ?? false
        Group {
            LabeledContent("Широта") {
                TextField("57,8136", text: $latText)
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier("latitudeField")
            }
            if !latText.isEmpty && !latOK {
                Text("Широта — число от −90 до 90 (север со знаком +).")
                    .font(.footnote).foregroundStyle(.red)
            }
            LabeledContent("Долгота") {
                TextField("28,3496", text: $lonText)
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier("longitudeField")
            }
            if !lonText.isEmpty && !lonOK {
                Text("Долгота — число от −180 до 180 (восток со знаком +).")
                    .font(.footnote).foregroundStyle(.red)
            }
            Button(saved ? "Сохранено" : "Сохранить координаты") {
                if let lat, let lon, latOK, lonOK {
                    settings.customLatitude = lat
                    settings.customLongitude = lon
                    saved = true
                }
            }
            .disabled(!(latOK && lonOK))
        }
        .onAppear {
            latText = format(settings.customLatitude)
            lonText = format(settings.customLongitude)
        }
        .onChange(of: latText) { _, _ in saved = false }
        .onChange(of: lonText) { _, _ in saved = false }
    }

    private func format(_ x: Double) -> String {
        String(format: "%.4f", x).replacingOccurrences(of: ".", with: ",")
    }
}

struct CityList: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let cities = q.isEmpty ? Places.all : Places.all.filter {
            $0.name.lowercased().contains(q) || $0.country.lowercased().contains(q)
        }
        List(cities) { city in
            Button {
                settings.cityID = city.id
                dismiss()
            } label: {
                HStack {
                    VStack(alignment: .leading) {
                        Text(city.name).foregroundStyle(.primary)
                        Text("\(city.country) · \(Places.coordinateText(city.point))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if city.id == settings.cityID {
                        Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: "Город или страна")
        .navigationTitle("Город")
    }
}

struct TimeZoneList: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private struct Row: Identifiable {
        let id: String
        let title: String
        let offset: String
        let seconds: Int
    }

    private static let rows: [Row] = {
        let now = Date()
        return TimeZone.knownTimeZoneIdentifiers.compactMap { id -> Row? in
            guard let tz = TimeZone(identifier: id) else { return nil }
            return Row(id: id, title: TimeZoneNames.name(tz), offset: TimeZoneNames.offset(tz, at: now),
                       seconds: tz.secondsFromGMT(for: now))
        }
        .sorted { ($0.seconds, $0.title) < ($1.seconds, $1.title) }
    }()

    var body: some View {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let rows = q.isEmpty ? Self.rows : Self.rows.filter {
            $0.title.lowercased().contains(q) || $0.id.lowercased().contains(q) || $0.offset.lowercased().contains(q)
        }
        List(rows) { row in
            Button {
                settings.manualTimeZoneID = row.id
                dismiss()
            } label: {
                HStack {
                    VStack(alignment: .leading) {
                        Text(row.title).foregroundStyle(.primary)
                        Text(row.id).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(row.offset).foregroundStyle(.secondary)
                    if row.id == settings.manualTimeZoneID {
                        Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: "Город, пояс или UTC+3")
        .navigationTitle("Часовой пояс")
    }
}
