import SwiftUI

struct SettingsView: View {
    let service: LocationHeadingService
    @Bindable var settings: AppSettings

    @State private var showCalibrationSheet = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $settings.appearance) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Text(appearance.label).tag(appearance)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("appearancePicker")
                }

                Section("Compass") {
                    Picker("Distance Unit", selection: $settings.distanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.label).tag(unit)
                        }
                    }
                    .accessibilityIdentifier("distanceUnitPicker")

                    Toggle("Haptic Tap When Aligned (±3°)", isOn: $settings.hapticsEnabled)

                    Button {
                        showCalibrationSheet = true
                    } label: {
                        Label("Figure-8 Calibration Guide", systemImage: "infinity.circle")
                    }
                }

                Section("Prayer Times (Offline)") {
                    Picker("Calculation Method", selection: $settings.calculationMethod) {
                        ForEach(PrayerCalculationMethod.allCases) { method in
                            Text(method.displayName).tag(method)
                        }
                    }

                    Picker("Asr Juristic Method", selection: $settings.asrMethod) {
                        ForEach(AsrJuristicMethod.allCases) { method in
                            Text(method.displayName).tag(method)
                        }
                    }
                }

                Section("About") {
                    LabeledContent("Kaaba Coordinates", value: "21.4225° N, 39.8262° E")
                    LabeledContent("Alignment Tolerance", value: "±3°")
                    LabeledContent("Offline Mode", value: "100% On-Device")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showCalibrationSheet) {
                CalibrationSheetView(headingAccuracy: service.headingAccuracy)
            }
        }
    }
}
