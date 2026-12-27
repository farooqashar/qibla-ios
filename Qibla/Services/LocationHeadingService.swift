import CoreLocation
import Foundation
import UIKit

@MainActor
@Observable
public final class LocationHeadingService: NSObject, CLLocationManagerDelegate {
    public private(set) var activeLocation: CachedLocation?
    public private(set) var headingDegrees: Double = 0.0
    public private(set) var headingAccuracy: Double = 10.0
    public private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    public private(set) var isRequestingLocation: Bool = false
    public private(set) var isAligned: Bool = false
    public private(set) var locationErrorMessage: String?

    /// True when running in UI tests or on iOS Simulator without a hardware magnetometer.
    public var isSimulatedHeadingMode: Bool

    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private let settings: AppSettings
    private let impactGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let notificationGenerator = UINotificationFeedbackGenerator()

    private var hasFetchedGPSOnce = false
    private var locationGeneration: Int = 0
    private let isUITestMode: Bool

    public init(settings: AppSettings) {
        self.settings = settings
        let args = ProcessInfo.processInfo.arguments
        self.isUITestMode = args.contains("-UITestMode")

        #if targetEnvironment(simulator)
        self.isSimulatedHeadingMode = true
        #else
        self.isSimulatedHeadingMode = args.contains("-UITestMode") || args.contains("-MockHeading")
        #endif

        super.init()

        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        locationManager.headingFilter = 0.5
        authorizationStatus = locationManager.authorizationStatus

        impactGenerator.prepare()
        notificationGenerator.prepare()

        configureInitialState(arguments: args)
    }

    public var isLocationDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    public var qiblaBearing: Double? {
        guard let loc = activeLocation else { return nil }
        return QiblaCalculator.qiblaBearing(from: loc.coordinate)
    }

    public var distanceToKaabaKm: Double? {
        guard let loc = activeLocation else { return nil }
        return QiblaCalculator.distanceToKaabaKilometers(from: loc.coordinate)
    }

    /// Signed angular difference from current heading to Qibla (-180...180).
    public var angularDelta: Double {
        guard let bearing = qiblaBearing else { return 0 }
        return QiblaCalculator.shortestAngularDelta(from: headingDegrees, to: bearing)
    }

    public var needsCalibration: Bool {
        QiblaCalculator.needsCalibration(headingAccuracy: headingAccuracy)
    }

    public var turnGuidance: String {
        QiblaCalculator.turnGuidance(delta: angularDelta, isAligned: isAligned)
    }

    // MARK: - Lifecycle

    public func start() {
        guard !isUITestMode else { return }

        if !isSimulatedHeadingMode && CLLocationManager.headingAvailable() {
            syncHeadingOrientation()
            locationManager.startUpdatingHeading()
        }

        // GPS once then offline: if we already have a cached location, don't force GPS unless requested.
        if activeLocation == nil {
            requestGPSLocationOnce()
        }
    }

    public func stop() {
        locationManager.stopUpdatingHeading()
    }

    public func requestGPSLocationOnce(force: Bool = false) {
        if isUITestMode { return }
        if !force && hasFetchedGPSOnce && activeLocation != nil { return }

        locationErrorMessage = nil
        let status = locationManager.authorizationStatus
        authorizationStatus = status

        switch status {
        case .notDetermined:
            isRequestingLocation = true
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            isRequestingLocation = true
            hasFetchedGPSOnce = true
            locationManager.requestLocation()
        case .denied, .restricted:
            isRequestingLocation = false
            locationErrorMessage = "Location access is off. Pick a city to continue offline."
        @unknown default:
            isRequestingLocation = false
        }
    }

    public func selectCity(_ city: City) {
        locationGeneration += 1
        isRequestingLocation = false
        geocoder.cancelGeocode()
        let cached = CachedLocation(
            latitude: city.latitude,
            longitude: city.longitude,
            displayName: city.displayName,
            source: .city,
            timeZoneIdentifier: city.timeZoneIdentifier,
            savedAt: Date()
        )
        activeLocation = cached
        settings.cachedLocation = cached
        locationErrorMessage = nil
        updateAlignmentState(triggerHaptic: false)
    }

    public func setSimulatedHeading(_ degrees: Double) {
        headingDegrees = QiblaCalculator.normalizeDegrees(degrees)
        updateAlignmentState(triggerHaptic: true)
    }

    public func setSimulatedAccuracy(_ accuracy: Double) {
        headingAccuracy = accuracy
    }

    // MARK: - Private Setup

    private func configureInitialState(arguments: [String]) {
        if let cityArg = argumentValue(after: "-MockCity", in: arguments),
           let city = City.find(identifierOrName: cityArg) {
            activeLocation = CachedLocation(
                latitude: city.latitude,
                longitude: city.longitude,
                displayName: city.displayName,
                source: .city,
                timeZoneIdentifier: city.timeZoneIdentifier,
                savedAt: Date()
            )
        } else if arguments.contains("-LocationDenied") {
            authorizationStatus = .denied
            activeLocation = nil
            locationErrorMessage = "Location access is off. Pick a city to continue offline."
        } else if let cached = settings.cachedLocation {
            activeLocation = cached
        } else if isSimulatedHeadingMode {
            // Provide a sensible offline default on Simulator so the compass is immediately usable.
            let fallback = City.defaultCity
            activeLocation = CachedLocation(
                latitude: fallback.latitude,
                longitude: fallback.longitude,
                displayName: fallback.displayName,
                source: .city,
                timeZoneIdentifier: fallback.timeZoneIdentifier,
                savedAt: Date()
            )
        }

        if let headingArg = argumentValue(after: "-MockHeading", in: arguments),
           let parsedHeading = Double(headingArg) {
            headingDegrees = QiblaCalculator.normalizeDegrees(parsedHeading)
        } else if isSimulatedHeadingMode {
            headingDegrees = 25.0
        }

        if let accuracyArg = argumentValue(after: "-MockAccuracy", in: arguments),
           let parsedAccuracy = Double(accuracyArg) {
            headingAccuracy = parsedAccuracy
        }

        updateAlignmentState(triggerHaptic: false)
    }

    private func argumentValue(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else {
            return nil
        }
        return arguments[index + 1]
    }

    private func updateAlignmentState(triggerHaptic: Bool) {
        guard let bearing = qiblaBearing else {
            isAligned = false
            return
        }

        let nowAligned = QiblaCalculator.isAligned(
            heading: headingDegrees,
            qiblaBearing: bearing,
            wasAligned: isAligned
        )

        if nowAligned && !isAligned && triggerHaptic && settings.hapticsEnabled {
            impactGenerator.impactOccurred(intensity: 0.9)
            notificationGenerator.notificationOccurred(.success)
            impactGenerator.prepare()
            notificationGenerator.prepare()
        }

        isAligned = nowAligned
    }

    private func resolvePlaceName(for location: CLLocation, generation: Int) {
        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            Task { @MainActor [weak self] in
                guard let self, self.locationGeneration == generation else { return }
                let place = placemarks?.first
                let name: String
                if let city = place?.locality, let country = place?.country {
                    name = "\(city), \(country)"
                } else if let city = place?.locality {
                    name = city
                } else if let nearest = City.nearest(to: location.coordinate) {
                    name = "Near \(nearest.name)"
                } else {
                    name = String(
                        format: "%.2f°, %.2f°",
                        location.coordinate.latitude,
                        location.coordinate.longitude
                    )
                }

                let updated = CachedLocation(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    displayName: name,
                    source: .gps,
                    timeZoneIdentifier: place?.timeZone?.identifier ?? TimeZone.current.identifier,
                    savedAt: Date()
                )
                self.activeLocation = updated
                self.settings.cachedLocation = updated
                self.updateAlignmentState(triggerHaptic: false)
            }
        }
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.authorizationStatus = status
            switch status {
            case .authorizedWhenInUse, .authorizedAlways:
                if self.isRequestingLocation || (self.activeLocation == nil && !self.hasFetchedGPSOnce) {
                    self.hasFetchedGPSOnce = true
                    self.isRequestingLocation = true
                    manager.requestLocation()
                }
            case .denied, .restricted:
                self.isRequestingLocation = false
                if self.activeLocation == nil {
                    self.locationErrorMessage = "Location access is off. Pick a city to continue offline."
                }
            default:
                break
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor [weak self] in
            guard let self, self.isRequestingLocation else { return }
            self.isRequestingLocation = false
            self.locationErrorMessage = nil
            self.locationGeneration += 1
            let generation = self.locationGeneration

            let fallbackName: String
            if let nearest = City.nearest(to: location.coordinate) {
                fallbackName = "Near \(nearest.name)"
            } else {
                fallbackName = String(
                    format: "%.2f°, %.2f°",
                    location.coordinate.latitude,
                    location.coordinate.longitude
                )
            }

            let cached = CachedLocation(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                displayName: fallbackName,
                source: .gps,
                timeZoneIdentifier: TimeZone.current.identifier,
                savedAt: Date()
            )
            self.activeLocation = cached
            self.settings.cachedLocation = cached
            self.updateAlignmentState(triggerHaptic: false)
            self.resolvePlaceName(for: location, generation: generation)
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isRequestingLocation = false
            if self.activeLocation == nil {
                self.locationErrorMessage = "Couldn't get GPS fix. Pick a city to use offline."
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let accuracy = newHeading.headingAccuracy
        let heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        Task { @MainActor [weak self] in
            guard let self, !self.isSimulatedHeadingMode else { return }
            self.syncHeadingOrientation()
            self.headingAccuracy = accuracy
            if accuracy >= 0 {
                self.headingDegrees = QiblaCalculator.normalizeDegrees(heading)
                self.updateAlignmentState(triggerHaptic: true)
            } else {
                self.isAligned = false
            }
        }
    }

    private func syncHeadingOrientation() {
        let interfaceOrientation = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.interfaceOrientation }
            .first
        let desired: CLDeviceOrientation
        switch interfaceOrientation {
        case .portrait: desired = .portrait
        case .portraitUpsideDown: desired = .portraitUpsideDown
        case .landscapeLeft: desired = .landscapeRight
        case .landscapeRight: desired = .landscapeLeft
        default: desired = .portrait
        }
        if locationManager.headingOrientation != desired {
            locationManager.headingOrientation = desired
        }
    }
}
