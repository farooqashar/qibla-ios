import SwiftUI

@main
struct QiblaApp: App {
    @State private var settings: AppSettings
    @State private var locationService: LocationHeadingService

    init() {
        let appSettings = AppSettings()
        _settings = State(initialValue: appSettings)
        _locationService = State(initialValue: LocationHeadingService(settings: appSettings))
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(service: locationService, settings: settings)
                .preferredColorScheme(settings.appearance.colorScheme)
        }
    }
}
