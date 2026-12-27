import CoreLocation
import Foundation

public struct City: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let name: String
    public let country: String
    public let region: String
    public let latitude: Double
    public let longitude: Double
    public let timeZoneIdentifier: String

    public init(
        id: String,
        name: String,
        country: String,
        region: String,
        latitude: Double,
        longitude: Double,
        timeZoneIdentifier: String
    ) {
        self.id = id
        self.name = name
        self.country = country
        self.region = region
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    public var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    public var displayName: String {
        "\(name), \(country)"
    }

    public var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }

    public var qiblaBearing: Double {
        QiblaCalculator.qiblaBearing(latitude: latitude, longitude: longitude)
    }

    public var distanceToKaabaKm: Double {
        QiblaCalculator.distanceToKaabaKilometers(latitude: latitude, longitude: longitude)
    }

    public static let defaultCity = City(
        id: "new-york",
        name: "New York",
        country: "United States",
        region: "North America",
        latitude: 40.7128,
        longitude: -74.0060,
        timeZoneIdentifier: "America/New_York"
    )

    public static let catalog: [City] = [
        // North America
        City(id: "new-york", name: "New York", country: "United States", region: "North America", latitude: 40.7128, longitude: -74.0060, timeZoneIdentifier: "America/New_York"),
        City(id: "san-francisco", name: "San Francisco", country: "United States", region: "North America", latitude: 37.7749, longitude: -122.4194, timeZoneIdentifier: "America/Los_Angeles"),
        City(id: "los-angeles", name: "Los Angeles", country: "United States", region: "North America", latitude: 34.0522, longitude: -118.2437, timeZoneIdentifier: "America/Los_Angeles"),
        City(id: "chicago", name: "Chicago", country: "United States", region: "North America", latitude: 41.8781, longitude: -87.6298, timeZoneIdentifier: "America/Chicago"),
        City(id: "houston", name: "Houston", country: "United States", region: "North America", latitude: 29.7604, longitude: -95.3698, timeZoneIdentifier: "America/Chicago"),
        City(id: "dallas", name: "Dallas", country: "United States", region: "North America", latitude: 32.7767, longitude: -96.7970, timeZoneIdentifier: "America/Chicago"),
        City(id: "seattle", name: "Seattle", country: "United States", region: "North America", latitude: 47.6062, longitude: -122.3321, timeZoneIdentifier: "America/Los_Angeles"),
        City(id: "washington-dc", name: "Washington, D.C.", country: "United States", region: "North America", latitude: 38.9072, longitude: -77.0369, timeZoneIdentifier: "America/New_York"),
        City(id: "boston", name: "Boston", country: "United States", region: "North America", latitude: 42.3601, longitude: -71.0589, timeZoneIdentifier: "America/New_York"),
        City(id: "atlanta", name: "Atlanta", country: "United States", region: "North America", latitude: 33.7490, longitude: -84.3880, timeZoneIdentifier: "America/New_York"),
        City(id: "detroit", name: "Detroit", country: "United States", region: "North America", latitude: 42.3314, longitude: -83.0458, timeZoneIdentifier: "America/Detroit"),
        City(id: "miami", name: "Miami", country: "United States", region: "North America", latitude: 25.7617, longitude: -80.1918, timeZoneIdentifier: "America/New_York"),
        City(id: "toronto", name: "Toronto", country: "Canada", region: "North America", latitude: 43.6532, longitude: -79.3832, timeZoneIdentifier: "America/Toronto"),
        City(id: "vancouver", name: "Vancouver", country: "Canada", region: "North America", latitude: 49.2827, longitude: -123.1207, timeZoneIdentifier: "America/Vancouver"),
        City(id: "montreal", name: "Montreal", country: "Canada", region: "North America", latitude: 45.5017, longitude: -73.5673, timeZoneIdentifier: "America/Toronto"),
        City(id: "mexico-city", name: "Mexico City", country: "Mexico", region: "North America", latitude: 19.4326, longitude: -99.1332, timeZoneIdentifier: "America/Mexico_City"),

        // Europe
        City(id: "london", name: "London", country: "United Kingdom", region: "Europe", latitude: 51.5074, longitude: -0.1278, timeZoneIdentifier: "Europe/London"),
        City(id: "manchester", name: "Manchester", country: "United Kingdom", region: "Europe", latitude: 53.4808, longitude: -2.2426, timeZoneIdentifier: "Europe/London"),
        City(id: "birmingham", name: "Birmingham", country: "United Kingdom", region: "Europe", latitude: 52.4862, longitude: -1.8904, timeZoneIdentifier: "Europe/London"),
        City(id: "paris", name: "Paris", country: "France", region: "Europe", latitude: 48.8566, longitude: 2.3522, timeZoneIdentifier: "Europe/Paris"),
        City(id: "berlin", name: "Berlin", country: "Germany", region: "Europe", latitude: 52.5200, longitude: 13.4050, timeZoneIdentifier: "Europe/Berlin"),
        City(id: "amsterdam", name: "Amsterdam", country: "Netherlands", region: "Europe", latitude: 52.3676, longitude: 4.9041, timeZoneIdentifier: "Europe/Amsterdam"),
        City(id: "madrid", name: "Madrid", country: "Spain", region: "Europe", latitude: 40.4168, longitude: -3.7038, timeZoneIdentifier: "Europe/Madrid"),
        City(id: "rome", name: "Rome", country: "Italy", region: "Europe", latitude: 41.9028, longitude: 12.4964, timeZoneIdentifier: "Europe/Rome"),
        City(id: "istanbul", name: "Istanbul", country: "Turkey", region: "Europe", latitude: 41.0082, longitude: 28.9784, timeZoneIdentifier: "Europe/Istanbul"),
        City(id: "vienna", name: "Vienna", country: "Austria", region: "Europe", latitude: 48.2082, longitude: 16.3738, timeZoneIdentifier: "Europe/Vienna"),
        City(id: "stockholm", name: "Stockholm", country: "Sweden", region: "Europe", latitude: 59.3293, longitude: 18.0686, timeZoneIdentifier: "Europe/Stockholm"),
        City(id: "sarajevo", name: "Sarajevo", country: "Bosnia and Herzegovina", region: "Europe", latitude: 43.8563, longitude: 18.4131, timeZoneIdentifier: "Europe/Sarajevo"),

        // Middle East & North Africa
        City(id: "mecca", name: "Mecca", country: "Saudi Arabia", region: "Middle East & North Africa", latitude: 21.4225, longitude: 39.8262, timeZoneIdentifier: "Asia/Riyadh"),
        City(id: "medina", name: "Medina", country: "Saudi Arabia", region: "Middle East & North Africa", latitude: 24.4672, longitude: 39.6112, timeZoneIdentifier: "Asia/Riyadh"),
        City(id: "riyadh", name: "Riyadh", country: "Saudi Arabia", region: "Middle East & North Africa", latitude: 24.7136, longitude: 46.6753, timeZoneIdentifier: "Asia/Riyadh"),
        City(id: "jeddah", name: "Jeddah", country: "Saudi Arabia", region: "Middle East & North Africa", latitude: 21.4858, longitude: 39.1925, timeZoneIdentifier: "Asia/Riyadh"),
        City(id: "dubai", name: "Dubai", country: "United Arab Emirates", region: "Middle East & North Africa", latitude: 25.2048, longitude: 55.2708, timeZoneIdentifier: "Asia/Dubai"),
        City(id: "abu-dhabi", name: "Abu Dhabi", country: "United Arab Emirates", region: "Middle East & North Africa", latitude: 24.4539, longitude: 54.3773, timeZoneIdentifier: "Asia/Dubai"),
        City(id: "doha", name: "Doha", country: "Qatar", region: "Middle East & North Africa", latitude: 25.2854, longitude: 51.5310, timeZoneIdentifier: "Asia/Qatar"),
        City(id: "cairo", name: "Cairo", country: "Egypt", region: "Middle East & North Africa", latitude: 30.0444, longitude: 31.2357, timeZoneIdentifier: "Africa/Cairo"),
        City(id: "amman", name: "Amman", country: "Jordan", region: "Middle East & North Africa", latitude: 31.9454, longitude: 35.9284, timeZoneIdentifier: "Asia/Amman"),
        City(id: "jerusalem", name: "Jerusalem", country: "Palestine", region: "Middle East & North Africa", latitude: 31.7683, longitude: 35.2137, timeZoneIdentifier: "Asia/Jerusalem"),
        City(id: "casablanca", name: "Casablanca", country: "Morocco", region: "Middle East & North Africa", latitude: 33.5731, longitude: -7.5898, timeZoneIdentifier: "Africa/Casablanca"),
        City(id: "tunis", name: "Tunis", country: "Tunisia", region: "Middle East & North Africa", latitude: 36.8065, longitude: 10.1815, timeZoneIdentifier: "Africa/Tunis"),
        City(id: "algiers", name: "Algiers", country: "Algeria", region: "Middle East & North Africa", latitude: 36.7538, longitude: 3.0588, timeZoneIdentifier: "Africa/Algiers"),

        // South & Southeast Asia
        City(id: "karachi", name: "Karachi", country: "Pakistan", region: "South & Southeast Asia", latitude: 24.8607, longitude: 67.0011, timeZoneIdentifier: "Asia/Karachi"),
        City(id: "lahore", name: "Lahore", country: "Pakistan", region: "South & Southeast Asia", latitude: 31.5204, longitude: 74.3587, timeZoneIdentifier: "Asia/Karachi"),
        City(id: "islamabad", name: "Islamabad", country: "Pakistan", region: "South & Southeast Asia", latitude: 33.6844, longitude: 73.0479, timeZoneIdentifier: "Asia/Karachi"),
        City(id: "mumbai", name: "Mumbai", country: "India", region: "South & Southeast Asia", latitude: 19.0760, longitude: 72.8777, timeZoneIdentifier: "Asia/Kolkata"),
        City(id: "new-delhi", name: "New Delhi", country: "India", region: "South & Southeast Asia", latitude: 28.6139, longitude: 77.2090, timeZoneIdentifier: "Asia/Kolkata"),
        City(id: "hyderabad", name: "Hyderabad", country: "India", region: "South & Southeast Asia", latitude: 17.3850, longitude: 78.4867, timeZoneIdentifier: "Asia/Kolkata"),
        City(id: "dhaka", name: "Dhaka", country: "Bangladesh", region: "South & Southeast Asia", latitude: 23.8103, longitude: 90.4125, timeZoneIdentifier: "Asia/Dhaka"),
        City(id: "jakarta", name: "Jakarta", country: "Indonesia", region: "South & Southeast Asia", latitude: -6.2088, longitude: 106.8456, timeZoneIdentifier: "Asia/Jakarta"),
        City(id: "kuala-lumpur", name: "Kuala Lumpur", country: "Malaysia", region: "South & Southeast Asia", latitude: 3.1390, longitude: 101.6869, timeZoneIdentifier: "Asia/Kuala_Lumpur"),
        City(id: "singapore", name: "Singapore", country: "Singapore", region: "South & Southeast Asia", latitude: 1.3521, longitude: 103.8198, timeZoneIdentifier: "Asia/Singapore"),
        City(id: "bangkok", name: "Bangkok", country: "Thailand", region: "South & Southeast Asia", latitude: 13.7563, longitude: 100.5018, timeZoneIdentifier: "Asia/Bangkok"),

        // East Asia
        City(id: "tokyo", name: "Tokyo", country: "Japan", region: "East Asia", latitude: 35.6762, longitude: 139.6503, timeZoneIdentifier: "Asia/Tokyo"),
        City(id: "seoul", name: "Seoul", country: "South Korea", region: "East Asia", latitude: 37.5665, longitude: 126.9780, timeZoneIdentifier: "Asia/Seoul"),
        City(id: "beijing", name: "Beijing", country: "China", region: "East Asia", latitude: 39.9042, longitude: 116.4074, timeZoneIdentifier: "Asia/Shanghai"),
        City(id: "hong-kong", name: "Hong Kong", country: "China", region: "East Asia", latitude: 22.3193, longitude: 114.1694, timeZoneIdentifier: "Asia/Hong_Kong"),

        // Africa
        City(id: "cape-town", name: "Cape Town", country: "South Africa", region: "Africa", latitude: -33.9249, longitude: 18.4241, timeZoneIdentifier: "Africa/Johannesburg"),
        City(id: "johannesburg", name: "Johannesburg", country: "South Africa", region: "Africa", latitude: -26.2041, longitude: 28.0473, timeZoneIdentifier: "Africa/Johannesburg"),
        City(id: "lagos", name: "Lagos", country: "Nigeria", region: "Africa", latitude: 6.5244, longitude: 3.3792, timeZoneIdentifier: "Africa/Lagos"),
        City(id: "nairobi", name: "Nairobi", country: "Kenya", region: "Africa", latitude: -1.2921, longitude: 36.8219, timeZoneIdentifier: "Africa/Nairobi"),
        City(id: "dakar", name: "Dakar", country: "Senegal", region: "Africa", latitude: 14.7167, longitude: -17.4677, timeZoneIdentifier: "Africa/Dakar"),

        // South America & Oceania
        City(id: "sao-paulo", name: "São Paulo", country: "Brazil", region: "South America", latitude: -23.5505, longitude: -46.6333, timeZoneIdentifier: "America/Sao_Paulo"),
        City(id: "buenos-aires", name: "Buenos Aires", country: "Argentina", region: "South America", latitude: -34.6037, longitude: -58.3816, timeZoneIdentifier: "America/Argentina/Buenos_Aires"),
        City(id: "sydney", name: "Sydney", country: "Australia", region: "Oceania", latitude: -33.8688, longitude: 151.2093, timeZoneIdentifier: "Australia/Sydney"),
        City(id: "melbourne", name: "Melbourne", country: "Australia", region: "Oceania", latitude: -37.8136, longitude: 144.9631, timeZoneIdentifier: "Australia/Melbourne"),
        City(id: "auckland", name: "Auckland", country: "New Zealand", region: "Oceania", latitude: -36.8485, longitude: 174.7633, timeZoneIdentifier: "Pacific/Auckland"),
    ]

    public static func search(_ query: String) -> [City] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return catalog }
        let lowered = trimmed.lowercased()
        return catalog.filter {
            $0.name.lowercased().contains(lowered)
                || $0.country.lowercased().contains(lowered)
                || $0.region.lowercased().contains(lowered)
        }
    }

    public static func find(identifierOrName query: String) -> City? {
        let lowered = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return catalog.first { $0.id.lowercased() == lowered || $0.name.lowercased() == lowered }
    }

    public static func nearest(to coordinate: CLLocationCoordinate2D) -> City? {
        let target = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return catalog.min { lhs, rhs in
            let d1 = target.distance(from: CLLocation(latitude: lhs.latitude, longitude: lhs.longitude))
            let d2 = target.distance(from: CLLocation(latitude: rhs.latitude, longitude: rhs.longitude))
            return d1 < d2
        }
    }
}
