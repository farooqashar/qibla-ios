import CoreLocation
import Foundation

public enum DistanceUnit: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto
    case kilometers
    case miles

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: return "Automatic"
        case .kilometers: return "Kilometers (km)"
        case .miles: return "Miles (mi)"
        }
    }
}

public enum QiblaCalculator {
    /// Coordinates of the Kaaba in Al-Masjid al-Haram, Mecca, Saudi Arabia.
    public static let kaabaLatitude: Double = 21.422487
    public static let kaabaLongitude: Double = 39.826206

    public static var kaabaCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: kaabaLatitude, longitude: kaabaLongitude)
    }

    /// Alignment lock threshold in degrees (±3°).
    public static let alignmentThresholdDegrees: Double = 3.0

    /// Hysteresis exit threshold to prevent haptic chatter near the boundary.
    public static let alignmentExitThresholdDegrees: Double = 4.2

    /// Maximum acceptable heading accuracy in degrees before showing calibration hint.
    public static let calibrationAccuracyThreshold: Double = 25.0

    private static let earthRadiusKm: Double = 6371.0088
    private static let kmToMiles: Double = 0.621371192237334

    /// Calculates the initial great-circle bearing (in degrees clockwise from true North, 0..<360)
    /// from the given coordinate to the Kaaba.
    public static func qiblaBearing(from coordinate: CLLocationCoordinate2D) -> Double {
        qiblaBearing(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    /// Calculates the initial great-circle bearing (in degrees clockwise from true North, 0..<360)
    /// from the given latitude/longitude (in degrees) to the Kaaba.
    public static func qiblaBearing(latitude: Double, longitude: Double) -> Double {
        let lat1 = latitude.degreesToRadians
        let lon1 = longitude.degreesToRadians
        let lat2 = kaabaLatitude.degreesToRadians
        let lon2 = kaabaLongitude.degreesToRadians

        let deltaLon = lon2 - lon1
        let y = sin(deltaLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(deltaLon)

        // If the user is virtually at the Kaaba itself, return 0.
        if abs(x) < 1e-12 && abs(y) < 1e-12 {
            return 0.0
        }

        let radians = atan2(y, x)
        return normalizeDegrees(radians.radiansToDegrees)
    }

    /// Calculates the great-circle Haversine distance to the Kaaba in kilometers.
    public static func distanceToKaabaKilometers(from coordinate: CLLocationCoordinate2D) -> Double {
        distanceToKaabaKilometers(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    /// Calculates the great-circle Haversine distance to the Kaaba in kilometers.
    public static func distanceToKaabaKilometers(latitude: Double, longitude: Double) -> Double {
        let lat1 = latitude.degreesToRadians
        let lon1 = longitude.degreesToRadians
        let lat2 = kaabaLatitude.degreesToRadians
        let lon2 = kaabaLongitude.degreesToRadians

        let dLat = lat2 - lat1
        let dLon = lon2 - lon1

        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let clampedA = min(1.0, max(0.0, a))
        let c = 2 * atan2(sqrt(clampedA), sqrt(1 - clampedA))

        return earthRadiusKm * c
    }

    /// Calculates the great-circle distance to the Kaaba in statute miles.
    public static func distanceToKaabaMiles(from coordinate: CLLocationCoordinate2D) -> Double {
        distanceToKaabaKilometers(from: coordinate) * kmToMiles
    }

    /// Normalizes any angle in degrees into [0, 360).
    public static func normalizeDegrees(_ degrees: Double) -> Double {
        let mod = degrees.truncatingRemainder(dividingBy: 360.0)
        return mod < 0 ? mod + 360.0 : mod
    }

    /// Returns the signed shortest angular difference in degrees from `heading` to `targetBearing`,
    /// in the range (-180, 180].
    /// Positive means turn clockwise (right); negative means turn counter-clockwise (left).
    public static func shortestAngularDelta(from heading: Double, to targetBearing: Double) -> Double {
        let h = normalizeDegrees(heading)
        let t = normalizeDegrees(targetBearing)
        var delta = (t - h).truncatingRemainder(dividingBy: 360.0)
        if delta > 180.0 {
            delta -= 360.0
        } else if delta <= -180.0 {
            delta += 360.0
        }
        return delta
    }

    /// Determines whether the device heading is aligned with the Qibla bearing within ±3°
    /// (with slight hysteresis if already aligned).
    public static func isAligned(
        heading: Double,
        qiblaBearing: Double,
        wasAligned: Bool = false
    ) -> Bool {
        let absDelta = abs(shortestAngularDelta(from: heading, to: qiblaBearing))
        let threshold = wasAligned ? alignmentExitThresholdDegrees : alignmentThresholdDegrees
        return absDelta <= threshold
    }

    /// Returns true when the magnetometer heading accuracy warrants showing the figure-8 calibration hint.
    public static func needsCalibration(headingAccuracy: Double) -> Bool {
        headingAccuracy < 0 || headingAccuracy > calibrationAccuracyThreshold
    }

    /// Returns an 8-point cardinal direction label for a bearing in degrees.
    public static func cardinalDirection(for bearing: Double) -> String {
        let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let normalized = normalizeDegrees(bearing)
        let index = Int((normalized + 22.5) / 45.0) % 8
        return directions[index]
    }

    /// Returns human-readable directional guidance for the current heading delta.
    public static func turnGuidance(delta: Double, isAligned: Bool) -> String {
        if isAligned {
            return "Facing Qibla"
        }
        let rounded = max(1, Int(abs(delta).rounded()))
        if delta > 0 {
            return "Turn right \(rounded)°"
        } else {
            return "Turn left \(rounded)°"
        }
    }

    /// Formats the distance to Mecca according to the selected unit or current locale.
    public static func formattedDistance(
        kilometers: Double,
        unit: DistanceUnit = .auto,
        locale: Locale = .current
    ) -> String {
        let useMiles: Bool
        switch unit {
        case .auto:
            useMiles = locale.measurementSystem != .metric
        case .kilometers:
            useMiles = false
        case .miles:
            useMiles = true
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = kilometers < 10 ? 1 : 0

        if useMiles {
            let miles = kilometers * kmToMiles
            let text = formatter.string(from: NSNumber(value: miles)) ?? "\(Int(miles.rounded()))"
            return "\(text) mi"
        } else {
            let text = formatter.string(from: NSNumber(value: kilometers)) ?? "\(Int(kilometers.rounded()))"
            return "\(text) km"
        }
    }
}

private extension Double {
    var degreesToRadians: Double { self * .pi / 180.0 }
    var radiansToDegrees: Double { self * 180.0 / .pi }
}
