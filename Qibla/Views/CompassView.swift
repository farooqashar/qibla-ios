import SwiftUI

struct CompassView: View {
    let service: LocationHeadingService
    let settings: AppSettings

    @Environment(\.colorScheme) private var colorScheme
    @State private var showCityPicker = false
    @State private var showCalibrationSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                QiblaTheme.background(for: colorScheme)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        locationHeader

                        if let bearing = service.qiblaBearing,
                           let distanceKm = service.distanceToKaabaKm {
                            // Calibration warning banner when magnetometer accuracy is poor
                            if service.needsCalibration {
                                calibrationBanner
                            }

                            // Alignment status badge
                            alignmentStatusPill

                            // Main animated Qibla compass dial
                            CompassDialView(
                                headingDegrees: service.headingDegrees,
                                qiblaBearing: bearing,
                                angularDelta: service.angularDelta,
                                isAligned: service.isAligned
                            )
                            .padding(.vertical, 6)

                            // Qibla angle & distance to Mecca cards
                            metricsGrid(bearing: bearing, distanceKm: distanceKm)

                            // Heading readout & optional simulator mock heading slider
                            if service.isSimulatedHeadingMode && !ProcessInfo.processInfo.arguments.contains("-HideSimulatedControls") {
                                simulatorHeadingControls(qiblaBearing: bearing)
                            } else {
                                liveHeadingFooter
                            }
                        } else {
                            noLocationStateCard
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 96)
                }
            }
            .navigationTitle("Qibla")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCalibrationSheet = true
                    } label: {
                        Image(systemName: "infinity.circle")
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel("Compass Calibration")
                    .accessibilityIdentifier("calibrationToolbarButton")
                }
            }
            .sheet(isPresented: $showCityPicker) {
                CityPickerView(service: service, settings: settings)
            }
            .sheet(isPresented: $showCalibrationSheet) {
                CalibrationSheetView(headingAccuracy: service.headingAccuracy)
            }
            .onAppear {
                service.start()
            }
        }
    }

    // MARK: - Subviews

    private var locationHeader: some View {
        HStack(spacing: 10) {
            Button {
                showCityPicker = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: service.activeLocation?.source == .gps ? "location.fill" : "mappin.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(QiblaTheme.primaryAccent(for: colorScheme))

                    Text(service.activeLocation?.displayName ?? "Select City")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if service.activeLocation != nil {
                        Text("Offline")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(QiblaTheme.primaryAccent(for: colorScheme))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                QiblaTheme.primaryAccent(for: colorScheme).opacity(0.14),
                                in: Capsule()
                            )
                    }

                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(QiblaTheme.surface(for: colorScheme), in: Capsule())
                .overlay(Capsule().strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme)))
            }
            .accessibilityIdentifier("locationPickerButton")

            if !service.isLocationDenied && !service.isSimulatedHeadingMode {
                Button {
                    service.requestGPSLocationOnce(force: true)
                } label: {
                    Group {
                        if service.isRequestingLocation {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .frame(width: 36, height: 36)
                    .background(QiblaTheme.surface(for: colorScheme), in: Circle())
                    .overlay(Circle().strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme)))
                }
                .accessibilityLabel("Refresh GPS Location")
            }
        }
    }

    private var calibrationBanner: some View {
        Button {
            showCalibrationSheet = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Calibrate Compass")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Move your phone in a figure 8 for accurate direction")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .background(Color.orange.opacity(colorScheme == .dark ? 0.16 : 0.12), in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.orange.opacity(0.35), lineWidth: 1)
            )
        }
        .accessibilityIdentifier("calibrationBannerButton")
    }

    private var alignmentStatusPill: some View {
        let alignedColor = QiblaTheme.alignedGreen(for: colorScheme)
        return HStack(spacing: 8) {
            Image(systemName: service.isAligned ? "checkmark.seal.fill" : "safari")
                .font(.subheadline.weight(.semibold))
            Text(service.turnGuidance)
                .font(.subheadline.weight(.bold).monospacedDigit())
        }
        .foregroundStyle(service.isAligned ? Color.white : Color.primary)
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background(
            service.isAligned ? alignedColor : QiblaTheme.surface(for: colorScheme),
            in: Capsule()
        )
        .overlay(
            Capsule()
                .strokeBorder(
                    service.isAligned ? alignedColor : QiblaTheme.surfaceBorder(for: colorScheme),
                    lineWidth: 1
                )
        )
        .shadow(color: service.isAligned ? alignedColor.opacity(0.35) : .clear, radius: 10, x: 0, y: 4)
        .animation(.easeInOut(duration: 0.2), value: service.isAligned)
        .accessibilityIdentifier("alignmentStatusLabel")
    }

    private func metricsGrid(bearing: Double, distanceKm: Double) -> some View {
        HStack(spacing: 12) {
            metricCard(
                title: "Qibla Angle",
                value: "\(Int(bearing.rounded()))° \(QiblaCalculator.cardinalDirection(for: bearing))",
                subtitle: "From True North",
                icon: "location.north.line.fill",
                identifier: "qiblaAngleValue"
            )

            metricCard(
                title: "Distance to Mecca",
                value: QiblaCalculator.formattedDistance(kilometers: distanceKm, unit: settings.distanceUnit),
                subtitle: "To the Kaaba",
                icon: "building.columns.fill",
                identifier: "meccaDistanceValue"
            )
        }
    }

    private func metricCard(
        title: String,
        value: String,
        subtitle: String,
        icon: String,
        identifier: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(QiblaTheme.gold(for: colorScheme))
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityIdentifier(identifier)

            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(QiblaTheme.surface(for: colorScheme), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme))
        )
    }

    private var liveHeadingFooter: some View {
        HStack {
            Text("Heading \(Int(service.headingDegrees.rounded()))° \(QiblaCalculator.cardinalDirection(for: service.headingDegrees))")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
            Spacer()
            Button("Figure-8 Help") {
                showCalibrationSheet = true
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(QiblaTheme.primaryAccent(for: colorScheme))
        }
        .padding(.horizontal, 4)
    }

    private func simulatorHeadingControls(qiblaBearing: Double) -> some View {
        VStack(spacing: 10) {
            HStack {
                Label("Simulated Heading", systemImage: "dial.medium")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(service.headingDegrees.rounded()))°")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .accessibilityIdentifier("simulatedHeadingValue")
            }

            Slider(
                value: Binding(
                    get: { service.headingDegrees },
                    set: { service.setSimulatedHeading($0) }
                ),
                in: 0...359,
                step: 1
            )
            .tint(service.isAligned ? QiblaTheme.alignedGreen(for: colorScheme) : QiblaTheme.primaryAccent(for: colorScheme))
            .accessibilityIdentifier("simulatedHeadingSlider")

            HStack(spacing: 10) {
                Button {
                    service.setSimulatedHeading(qiblaBearing)
                } label: {
                    Label("Snap to Qibla", systemImage: "scope")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                }
                .buttonStyle(.borderedProminent)
                .tint(QiblaTheme.alignedGreen(for: colorScheme))
                .accessibilityIdentifier("snapToQiblaButton")

                Button {
                    service.setSimulatedHeading(QiblaCalculator.normalizeDegrees(qiblaBearing + 45))
                } label: {
                    Text("Offset +45°")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("offsetHeadingButton")
            }
        }
        .padding(14)
        .background(QiblaTheme.surface(for: colorScheme), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme))
        )
    }

    private var noLocationStateCard: some View {
        VStack(spacing: 16) {
            Image(systemName: service.isLocationDenied ? "location.slash.circle.fill" : "location.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(QiblaTheme.primaryAccent(for: colorScheme))

            Text(service.isLocationDenied ? "Location Access Denied" : "Set Your Location")
                .font(.title3.bold())
                .accessibilityIdentifier("noLocationTitle")

            Text(service.locationErrorMessage ?? "Qibla checks your GPS once and works completely offline afterward, or you can pick any city manually.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showCityPicker = true
            } label: {
                Label("Choose a City", systemImage: "globe")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(QiblaTheme.primaryAccent(for: colorScheme))
            .accessibilityIdentifier("chooseCityEmptyStateButton")

            if service.isLocationDenied, let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Open iOS Settings", destination: url)
                    .font(.subheadline.weight(.medium))
            }
        }
        .padding(24)
        .background(QiblaTheme.surface(for: colorScheme), in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(QiblaTheme.surfaceBorder(for: colorScheme))
        )
        .padding(.top, 24)
    }
}
