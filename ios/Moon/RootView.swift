import SwiftUI
import UIKit

enum Theme {
    static let background = Color(red: 0.035, green: 0.04, blue: 0.07)
    static let bar = LinearGradient(colors: [Color(white: 0.22), Color(white: 0.10)], startPoint: .top, endPoint: .bottom)
    static let cell = LinearGradient(colors: [Color(white: 0.24), Color(white: 0.11)], startPoint: .top, endPoint: .bottom)
    static let selectedCell = LinearGradient(colors: [Color(red: 0.42, green: 0.80, blue: 0.25), Color(red: 0.12, green: 0.42, blue: 0.08)],
                                             startPoint: .top, endPoint: .bottom)
    static let title = Color(red: 1.0, green: 0.97, blue: 0.82)
    static let ring = Color(red: 0.93, green: 0.95, blue: 0.86)
    static let moonArc = Color(red: 0.36, green: 0.88, blue: 0.22)
    static let sunArc = Color(red: 0.98, green: 0.55, blue: 0.13)
}

/// Корневой экран: календарь или день, снизу переключатель «Лунный месяц / Григорианский».
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            ZStack {
                if model.showingDay {
                    DayScreen()
                        .transition(.move(edge: .trailing))
                } else {
                    CalendarScreen()
                        .transition(.move(edge: .leading))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            BottomBar()
        }
        .background(Theme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sheet(isPresented: $model.showingSettings) {
            SettingsScreen()
                .environment(model)
                .environment(settings)
        }
        .sheet(isPresented: $model.showingDatePicker) {
            DatePickerSheet()
                .environment(model)
                .environment(settings)
                .presentationDetents([.height(340)])
        }
        // Смена системного часового пояса, полночь, возврат в приложение — пересчёт.
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            settings.systemTimeZoneDidChange()
            model.tick()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            settings.systemTimeZoneDidChange()
            model.tick()
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            model.tick()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                settings.systemTimeZoneDidChange()
                settings.refreshLocation()
                model.tick()
            }
        }
    }
}

struct TopBar: View {
    var leading: AnyView
    var title: String
    var onPrevious: () -> Void
    var onNext: () -> Void

    var body: some View {
        ZStack {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 110)
            HStack {
                leading
                Spacer()
                HStack(spacing: 0) {
                    BarIconButton(systemName: "arrowtriangle.left.fill", label: "Назад", action: onPrevious)
                    Divider().frame(height: 22).overlay(Color.black.opacity(0.5))
                    BarIconButton(systemName: "arrowtriangle.right.fill", label: "Вперёд", action: onNext)
                }
                .background(RoundedRectangle(cornerRadius: 7).fill(Color(white: 0.3)))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.white.opacity(0.18)))
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 48)
        .background(Theme.bar)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.black).frame(height: 1) }
    }
}

struct BarIconButton: View {
    var systemName: String
    var label: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct BackButton: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Image(systemName: "chevron.left").font(.system(size: 13, weight: .bold))
                Text(title).font(.system(size: 13, weight: .semibold)).lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color(white: 0.3)))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.white.opacity(0.18)))
        }
        .buttonStyle(.plain)
    }
}

/// Нижняя панель: «Лунный месяц / Григорианский» и шестерёнка настроек.
struct BottomBar: View {
    @Environment(AppModel.self) private var model
    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    model.tick()
                    model.goToToday(settings.moonCalendar.calendar)
                }
            } label: {
                Text("Сегодня")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 76, height: 44)
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                segment(.lunar)
                segment(.gregorian)
            }
            .padding(2)
            .background(Capsule().fill(Color.black.opacity(0.45)))
            Spacer(minLength: 0)
            Button {
                model.showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 19))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(width: 76, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Настройки")
        }
        .padding(.vertical, 4)
        .background(Theme.bar.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(Color.black).frame(height: 1) }
    }

    private func segment(_ m: AppModel.Mode) -> some View {
        let on = model.mode == m
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                if model.mode != m {
                    model.mode = m
                    model.lunarAnchor = model.selected
                    model.shownMonth = model.selected
                }
                model.showingDay = false
                model.showingBigMoon = false
            }
        } label: {
            Text(m.title)
                .font(.system(size: 13, weight: on ? .bold : .medium))
                .foregroundStyle(on ? Color.white : Color.white.opacity(0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(Capsule().fill(on ? Color(white: 0.32) : Color.clear))
        }
        .buttonStyle(.plain)
    }
}
