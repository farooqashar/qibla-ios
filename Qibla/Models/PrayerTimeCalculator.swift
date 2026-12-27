import CoreLocation
import Foundation

public enum PrayerCalculationMethod: String, CaseIterable, Identifiable, Codable, Sendable {
    case isna
    case mwl
    case ummAlQura
    case egyptian
    case karachi

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .isna: return "ISNA (North America)"
        case .mwl: return "Muslim World League"
        case .ummAlQura: return "Umm al-Qura (Makkah)"
        case .egyptian: return "Egyptian General Authority"
        case .karachi: return "University of Karachi"
        }
    }

    public var shortName: String {
        switch self {
        case .isna: return "ISNA"
        case .mwl: return "MWL"
        case .ummAlQura: return "Makkah"
        case .egyptian: return "Egyptian"
        case .karachi: return "Karachi"
        }
    }

    var fajrAngle: Double {
        switch self {
        case .isna: return 15.0
        case .mwl: return 18.0
        case .ummAlQura: return 18.5
        case .egyptian: return 19.5
        case .karachi: return 18.0
        }
    }

    /// Either an Isha depression angle in degrees or fixed minutes after Maghrib.
    var ishaAngle: Double? {
        switch self {
        case .isna: return 15.0
        case .mwl: return 17.0
        case .ummAlQura: return nil
        case .egyptian: return 17.5
        case .karachi: return 18.0
        }
    }

    var ishaMinutesAfterMaghrib: Double? {
        switch self {
        case .ummAlQura: return 90.0
        default: return nil
        }
    }
}

public enum AsrJuristicMethod: String, CaseIterable, Identifiable, Codable, Sendable {
    case standard
    case hanafi

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard: return "Standard (Shafi, Maliki, Hanbali)"
        case .hanafi: return "Hanafi"
        }
    }

    var shadowFactor: Double {
        switch self {
        case .standard: return 1.0
        case .hanafi: return 2.0
        }
    }
}

public enum PrayerName: String, CaseIterable, Identifiable, Sendable {
    case fajr = "Fajr"
    case sunrise = "Sunrise"
    case dhuhr = "Dhuhr"
    case asr = "Asr"
    case maghrib = "Maghrib"
    case isha = "Isha"

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .fajr: return "sun.horizon"
        case .sunrise: return "sunrise"
        case .dhuhr: return "sun.max"
        case .asr: return "sun.min"
        case .maghrib: return "sunset"
        case .isha: return "moon.stars"
        }
    }
}

public struct PrayerEntry: Identifiable, Hashable, Sendable {
    public let name: PrayerName
    public let time: Date

    public var id: PrayerName { name }
}

public struct PrayerSchedule: Sendable {
    public let date: Date
    public let entries: [PrayerEntry]
    public let method: PrayerCalculationMethod
    public let asrMethod: AsrJuristicMethod

    public func nextPrayer(after now: Date) -> PrayerEntry? {
        entries.first { $0.time > now }
    }
}

/// Offline astronomical prayer time calculator based on solar declination and equation of time.
public enum PrayerTimeCalculator {
    public static func calculate(
        for date: Date,
        coordinate: CLLocationCoordinate2D,
        timeZone: TimeZone = .current,
        method: PrayerCalculationMethod = .isna,
        asrMethod: AsrJuristicMethod = .standard
    ) -> PrayerSchedule {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 2026
        let month = comps.month ?? 1
        let day = comps.day ?? 1

        let startOfDay = calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? date
        let tzOffsetHours = Double(timeZone.secondsFromGMT(for: startOfDay)) / 3600.0

        let jd = julianDate(year: year, month: month, day: day) - coordinate.longitude / (15.0 * 24.0)
        let (declination, equationOfTime) = solarPosition(julianDate: jd)

        // Solar noon (Dhuhr) in local hours
        let dhuhrHours = fixHour(12.0 + tzOffsetHours - coordinate.longitude / 15.0 - equationOfTime)

        // Sunrise and Maghrib (sunset) use -0.833° for atmospheric refraction + solar disc radius
        let sunHalfDay = hourAngle(latitude: coordinate.latitude, declination: declination, angle: -0.833) ?? 6.0
        let sunriseHours = dhuhrHours - sunHalfDay
        let maghribHours = dhuhrHours + sunHalfDay

        // Fajr
        let fajrDelta = hourAngle(latitude: coordinate.latitude, declination: declination, angle: -method.fajrAngle)
            ?? (sunHalfDay + 1.5)
        let fajrHours = dhuhrHours - fajrDelta

        // Asr
        let asrAngle = asrElevationAngle(
            latitude: coordinate.latitude,
            declination: declination,
            shadowFactor: asrMethod.shadowFactor
        )
        let asrDelta = hourAngle(latitude: coordinate.latitude, declination: declination, angle: asrAngle) ?? 3.5
        let asrHours = dhuhrHours + asrDelta

        // Isha
        let ishaHours: Double
        if let minutes = method.ishaMinutesAfterMaghrib {
            var hijriCalendar = Calendar(identifier: .islamicUmmAlQura)
            hijriCalendar.timeZone = timeZone
            let isRamadan = hijriCalendar.component(.month, from: startOfDay) == 9
            let adjustedMinutes = (method == .ummAlQura && isRamadan) ? 120.0 : minutes
            ishaHours = maghribHours + adjustedMinutes / 60.0
        } else if let angle = method.ishaAngle {
            let ishaDelta = hourAngle(latitude: coordinate.latitude, declination: declination, angle: -angle)
                ?? (sunHalfDay + 1.5)
            ishaHours = dhuhrHours + ishaDelta
        } else {
            ishaHours = maghribHours + 1.5
        }

        func dateFromHours(_ hours: Double) -> Date {
            startOfDay.addingTimeInterval(hours * 3600.0)
        }

        let entries: [PrayerEntry] = [
            PrayerEntry(name: .fajr, time: dateFromHours(fajrHours)),
            PrayerEntry(name: .sunrise, time: dateFromHours(sunriseHours)),
            PrayerEntry(name: .dhuhr, time: dateFromHours(dhuhrHours)),
            PrayerEntry(name: .asr, time: dateFromHours(asrHours)),
            PrayerEntry(name: .maghrib, time: dateFromHours(maghribHours)),
            PrayerEntry(name: .isha, time: dateFromHours(ishaHours)),
        ]

        return PrayerSchedule(date: startOfDay, entries: entries, method: method, asrMethod: asrMethod)
    }

    private static func julianDate(year: Int, month: Int, day: Int) -> Double {
        var y = year
        var m = month
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = floor(Double(y) / 100.0)
        let b = 2.0 - a + floor(a / 4.0)
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + Double(day) + b - 1524.5
    }

    /// Returns solar declination (degrees) and equation of time (hours).
    private static func solarPosition(julianDate: Double) -> (declination: Double, equationOfTime: Double) {
        let d = julianDate - 2451545.0
        let g = fixAngle(357.529 + 0.98560028 * d)
        let q = fixAngle(280.459 + 0.98564736 * d)
        let l = fixAngle(q + 1.915 * sin(g.deg2rad) + 0.020 * sin(2 * g.deg2rad))

        let e = 23.439 - 0.00000036 * d
        let ra = atan2(cos(e.deg2rad) * sin(l.deg2rad), cos(l.deg2rad)).rad2deg / 15.0
        let eqt = q / 15.0 - fixHour(ra)
        let decl = asin(sin(e.deg2rad) * sin(l.deg2rad)).rad2deg
        return (decl, eqt)
    }

    /// Returns half-day duration in hours for a given solar elevation angle (in degrees).
    private static func hourAngle(latitude: Double, declination: Double, angle: Double) -> Double? {
        let latRad = latitude.deg2rad
        let declRad = declination.deg2rad
        let angleRad = angle.deg2rad

        let cosH = (sin(angleRad) - sin(latRad) * sin(declRad)) / (cos(latRad) * cos(declRad))
        guard cosH >= -1.0 && cosH <= 1.0 else {
            return nil
        }
        return acos(cosH).rad2deg / 15.0
    }

    private static func asrElevationAngle(latitude: Double, declination: Double, shadowFactor: Double) -> Double {
        let zenithDelta = abs(latitude - declination).deg2rad
        let cotAngle = shadowFactor + tan(zenithDelta)
        return atan(1.0 / cotAngle).rad2deg
    }

    private static func fixAngle(_ a: Double) -> Double {
        let mod = a.truncatingRemainder(dividingBy: 360.0)
        return mod < 0 ? mod + 360.0 : mod
    }

    private static func fixHour(_ h: Double) -> Double {
        let mod = h.truncatingRemainder(dividingBy: 24.0)
        return mod < 0 ? mod + 24.0 : mod
    }
}

private extension Double {
    var deg2rad: Double { self * .pi / 180.0 }
    var rad2deg: Double { self * 180.0 / .pi }
}
