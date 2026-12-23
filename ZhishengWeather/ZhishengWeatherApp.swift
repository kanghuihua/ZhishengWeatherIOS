import SwiftUI

@main
struct ZhishengWeatherApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(store.appearanceMode.colorScheme)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var tab = 0

    var body: some View {
        let weather = store.weather
        let theme = SkyTheme(
            style: store.interfaceStyle,
            isDark: colorScheme == .dark,
            weatherCode: weather?.current.weatherCode ?? 0,
            isDay: weather?.current.isDay ?? true
        )

        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("天气", systemImage: "cloud.sun.fill") }
                .tag(0)
            CalendarView()
                .tabItem { Label("日历", systemImage: "calendar") }
                .tag(1)
            CityView()
                .tabItem { Label("城市", systemImage: "building.2.fill") }
                .tag(2)
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
                .tag(3)
        }
        .environment(\.skyTheme, theme)
        .tint(theme.accent)
        .task {
            await store.refresh()
        }
    }
}
