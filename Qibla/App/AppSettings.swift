import CoreLocation
import Foundation
import SwiftUI

public enum AppAppearance: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

public enum LocationSource: String, Codable, Sendable {
    case gps
    case city
}

public struct CachedLocation: Codable, Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let displayName: String
    public let source: LocationSource
    public let timeZoneIdentifier: String
    public let savedAt: Date

    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    public var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }
}

@MainActor
@Observable
public final class AppSettings {
    private let defaults: UserDefaults

    private enum Keys {
        static let appearance = "qibla.appearance"
        static let distanceUnit = "qibla.distanceUnit"
        static let calculationMethod = "qibla.calculationMethod"
        static let asrMethod = "qibla.asrMethod"
        static let cachedLocation = "qibla.cachedLocation"
        static let hapticsEnabled = "qibla.hapticsEnabled"
    }

    public var appearance: AppAppearance {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    public var distanceUnit: DistanceUnit {
        didSet { defaults.set(distanceUnit.rawValue, forKey: Keys.distanceUnit) }
    }

    public var calculationMethod: PrayerCalculationMethod {
        didSet { defaults.set(calculationMethod.rawValue, forKey: Keys.calculationMethod) }
    }

    public var asrMethod: AsrJuristicMethod {
        didSet { defaults.set(asrMethod.rawValue, forKey: Keys.asrMethod) }
    }

    public var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: Keys.hapticsEnabled) }
    }

    public var cachedLocation: CachedLocation? {
        didSet {
            if let cachedLocation, let data = try? JSONEncoder().encode(cachedLocation) {
                defaults.set(data, forKey: Keys.cachedLocation)
            } else {
                defaults.removeObject(forKey: Keys.cachedLocation)
            }
        }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let args = ProcessInfo.processInfo.arguments
        if args.contains("-DarkMode") {
            self.appearance = .dark
        } else if args.contains("-LightMode") {
            self.appearance = .light
        } else if let raw = defaults.string(forKey: Keys.appearance),
                  let parsed = AppAppearance(rawValue: raw) {
            self.appearance = parsed
        } else {
            self.appearance = .system
        }

        if let raw = defaults.string(forKey: Keys.distanceUnit),
           let parsed = DistanceUnit(rawValue: raw) {
            self.distanceUnit = parsed
        } else {
            self.distanceUnit = .auto
        }

        if let raw = defaults.string(forKey: Keys.calculationMethod),
           let parsed = PrayerCalculationMethod(rawValue: raw) {
            self.calculationMethod = parsed
        } else {
            self.calculationMethod = .isna
        }

        if let raw = defaults.string(forKey: Keys.asrMethod),
           let parsed = AsrJuristicMethod(rawValue: raw) {
            self.asrMethod = parsed
        } else {
            self.asrMethod = .standard
        }

        if defaults.object(forKey: Keys.hapticsEnabled) != nil {
            self.hapticsEnabled = defaults.bool(forKey: Keys.hapticsEnabled)
        } else {
            self.hapticsEnabled = true
        }

        if let data = defaults.data(forKey: Keys.cachedLocation),
           let decoded = try? JSONDecoder().decode(CachedLocation.self, from: data) {
            self.cachedLocation = decoded
        } else {
            self.cachedLocation = nil
        }
    }
}
