import SwiftUI

struct MainTabView: View {
    let service: LocationHeadingService
    let settings: AppSettings

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: Int

    init(service: LocationHeadingService, settings: AppSettings) {
        self.service = service
        self.settings = settings

        let args = ProcessInfo.processInfo.arguments
        if args.contains("-InitialTabPrayers") {
            _selectedTab = State(initialValue: 1)
        } else if args.contains("-InitialTabSettings") {
            _selectedTab = State(initialValue: 2)
        } else {
            _selectedTab = State(initialValue: 0)
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            CompassView(service: service, settings: settings)
                .tabItem {
                    Label("Qibla", systemImage: "safari.fill")
                }
                .tag(0)

            PrayerTimesView(service: service, settings: settings)
                .tabItem {
                    Label("Prayers", systemImage: "clock.fill")
                }
                .tag(1)

            SettingsView(service: service, settings: settings)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(2)
        }
        .tint(QiblaTheme.primaryAccent(for: colorScheme))
    }
}
