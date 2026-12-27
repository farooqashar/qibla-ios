# Qibla Direction (iOS)

A fast, offline-first SwiftUI iOS compass that points to the Kaaba in Mecca, with green haptic alignment lock within 3°, figure-8 magnetometer calibration guidance, offline city picker, offline astronomical prayer times, dark mode, and a Home Screen widget.

## Screenshots

| Compass (Light) | Aligned Within ±3° | Dark Mode | Prayer Times | Calibration Hint |
| :---: | :---: | :---: | :---: | :---: |
| ![Compass Light](docs/screenshots/compass-light.png) | ![Compass Aligned](docs/screenshots/compass-aligned.png) | ![Compass Dark](docs/screenshots/compass-dark.png) | ![Prayer Times](docs/screenshots/prayer-times.png) | ![Calibration Hint](docs/screenshots/calibration-banner.png) |

## Features

- **Live Qibla Compass**: Large animated compass rose and Kaaba pointer showing your exact Qibla bearing (from True North) and great-circle distance to Mecca (`km` or `mi`).
- **±3° Green Alignment Lock & Haptics**: Turns emerald green with a tactile haptic tap the moment your iPhone points within 3° of the Kaaba (with hysteresis to prevent chatter).
- **GPS Once, Then 100% Offline**: Requests your GPS coordinates once, caches them locally on-device, and performs all spherical trigonometry and prayer calculations offline.
- **Offline City Picker**: If location access is denied (or whenever you want to check another city), choose from 65+ built-in world cities with instant search.
- **Figure-8 Calibration Hint**: Automatically warns when magnetometer accuracy degrades (`headingAccuracy < 0` or `> 25°`) and opens an animated figure-8 calibration guide.
- **Offline Prayer Times**: Pure-Swift astronomical calculator for Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha with selectable calculation methods (ISNA, MWL, Umm al-Qura, Egyptian, Karachi) and Standard/Hanafi Asr.
- **Dark Mode & Settings**: Supports System, Light, and Dark appearances, distance unit preference, and haptic toggle.
- **Home Screen Widget**: Small and medium WidgetKit widgets showing Qibla bearing, distance to Mecca, and next prayer time (configurable per city via App Intents — no paid App Groups required).

## Install on Your iPhone via Xcode (No App Store Needed)

You only need a Mac with Xcode 16+ and a free Apple ID (no paid Apple Developer Program required).

1. **Clone the repository** and open the project in Xcode:
   ```bash
   git clone https://github.com/farooqashar/qibla-ios.git
   cd qibla-ios
   open Qibla.xcodeproj
   ```
2. **Sign in with your Apple ID in Xcode**:
   - Open **Xcode → Settings → Accounts**, click **+**, and add your Apple ID.
3. **Configure Signing for both targets**:
   - Click the **Qibla** project in the left sidebar.
   - Select the **Qibla** target → **Signing & Capabilities**:
     - Check **Automatically manage signing**.
     - Select your **Personal Team** under **Team**.
     - Change **Bundle Identifier** to something unique (for example, `com.<yourname>.qibla`).
   - Select the **QiblaWidget** target → **Signing & Capabilities**:
     - Select the same **Personal Team**.
     - Set **Bundle Identifier** to match the app prefix (for example, `com.<yourname>.qibla.widget`).
4. **Connect your iPhone** via USB (or pair over Wi-Fi) and select it in the Xcode device selector at the top.
   - On iOS 16+, enable **Developer Mode** on your iPhone under **Settings → Privacy & Security → Developer Mode** if prompted, then restart your iPhone.
5. **Build & Run** (`⌘R`).
6. **Trust your developer certificate** on iPhone (first install only):
   - Open **Settings → General → VPN & Device Management**, tap your Apple ID under *Developer App*, and tap **Trust**.
   - Launch **Qibla** from your Home Screen.

> **Note on Free Apple ID Signing**: Apps installed with a free Personal Team expire after 7 days. Reconnect your iPhone and press `⌘R` in Xcode to renew for another 7 days.

## Running in the iOS Simulator

Because the iOS Simulator does not have a hardware magnetometer, the app automatically displays a **Simulated Heading** slider and **Snap to Qibla** button when running in Simulator so you can sweep the compass through 0°–359° and test the ±3° green alignment lock.

## Running Tests

The project includes unit tests for spherical bearing/Haversine/alignment/prayer-time math (`QiblaTests`) and simulator UI tests using mocked headings and location-denied states (`QiblaUITests`):

```bash
xcodebuild test \
  -project Qibla.xcodeproj \
  -scheme Qibla \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  CODE_SIGNING_ALLOWED=NO
```

Or press `⌘U` inside Xcode.

## Project Structure

- `Qibla/Models/QiblaCalculator.swift` — Great-circle bearing, Haversine distance, angular delta, ±3° alignment hysteresis, and calibration thresholds.
- `Qibla/Models/City.swift` — Curated offline catalog of 65+ global cities with search and nearest-city fallback.
- `Qibla/Models/PrayerTimeCalculator.swift` — Offline NOAA/solar astronomical prayer time engine.
- `Qibla/Services/LocationHeadingService.swift` — One-shot CoreLocation GPS + offline caching, magnetometer heading, haptics, and simulator/UI-test mock support.
- `Qibla/Views/` — SwiftUI views (`CompassView`, `CompassDialView`, `CalibrationSheetView`, `CityPickerView`, `PrayerTimesView`, `SettingsView`).
- `QiblaWidget/QiblaWidget.swift` — WidgetKit extension (`systemSmall` & `systemMedium`).
- `project.yml` — [XcodeGen](https://github.com/yonaskolb/XcodeGen) specification (committed `Qibla.xcodeproj` is ready to open directly without installing XcodeGen).
