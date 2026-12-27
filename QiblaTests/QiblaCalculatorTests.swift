import CoreLocation
import XCTest
@testable import Qibla

final class QiblaCalculatorTests: XCTestCase {
    // MARK: - Great-Circle Bearing Tests

    func testQiblaBearingFromMajorCities() {
        // Verified great-circle initial bearings to Kaaba (21.422487° N, 39.826206° E)
        let cases: [(name: String, lat: Double, lon: Double, expected: Double, tolerance: Double)] = [
            ("New York", 40.7128, -74.0060, 58.48, 0.5),
            ("San Francisco", 37.7749, -122.4194, 18.84, 0.5),
            ("London", 51.5074, -0.1278, 118.99, 0.5),
            ("Paris", 48.8566, 2.3522, 119.16, 0.5),
            ("Istanbul", 41.0082, 28.9784, 151.67, 0.5),
            ("Cairo", 30.0444, 31.2357, 136.14, 0.5),
            ("Karachi", 24.8607, 67.0011, 267.64, 0.5),
            ("Jakarta", -6.2088, 106.8456, 295.15, 0.5),
            ("Tokyo", 35.6762, 139.6503, 293.02, 0.5),
            ("Sydney", -33.8688, 151.2093, 277.50, 0.5),
            ("Cape Town", -33.9249, 18.4241, 23.16, 0.5),
            ("Sao Paulo", -23.5505, -46.6333, 68.88, 0.5),
        ]

        for testCase in cases {
            let bearing = QiblaCalculator.qiblaBearing(latitude: testCase.lat, longitude: testCase.lon)
            XCTAssertEqual(
                bearing,
                testCase.expected,
                accuracy: testCase.tolerance,
                "\(testCase.name) bearing mismatch: got \(bearing), expected \(testCase.expected)"
            )
            XCTAssertGreaterThanOrEqual(bearing, 0.0)
            XCTAssertLessThan(bearing, 360.0)
        }
    }

    func testQiblaBearingAtKaabaReturnsZero() {
        let bearing = QiblaCalculator.qiblaBearing(
            latitude: QiblaCalculator.kaabaLatitude,
            longitude: QiblaCalculator.kaabaLongitude
        )
        XCTAssertEqual(bearing, 0.0, accuracy: 0.001)
    }

    func testQiblaBearingDueSouthOfKaabaPointsNorth() {
        let bearing = QiblaCalculator.qiblaBearing(
            latitude: 0.0,
            longitude: QiblaCalculator.kaabaLongitude
        )
        XCTAssertEqual(bearing, 0.0, accuracy: 0.01)
    }

    func testQiblaBearingDueNorthOfKaabaPointsSouth() {
        let bearing = QiblaCalculator.qiblaBearing(
            latitude: 50.0,
            longitude: QiblaCalculator.kaabaLongitude
        )
        XCTAssertEqual(bearing, 180.0, accuracy: 0.01)
    }

    // MARK: - Haversine Distance Tests

    func testDistanceToKaabaFromMajorCities() {
        // New York -> Mecca is ~10,305 km
        let nyc = QiblaCalculator.distanceToKaabaKilometers(latitude: 40.7128, longitude: -74.0060)
        XCTAssertEqual(nyc, 10305, accuracy: 30)

        // London -> Mecca is ~4,800 km
        let london = QiblaCalculator.distanceToKaabaKilometers(latitude: 51.5074, longitude: -0.1278)
        XCTAssertEqual(london, 4800, accuracy: 30)

        // Tokyo -> Mecca is ~9,480 km
        let tokyo = QiblaCalculator.distanceToKaabaKilometers(latitude: 35.6762, longitude: 139.6503)
        XCTAssertEqual(tokyo, 9480, accuracy: 40)

        // At Kaaba -> 0 km
        let atKaaba = QiblaCalculator.distanceToKaabaKilometers(
            latitude: QiblaCalculator.kaabaLatitude,
            longitude: QiblaCalculator.kaabaLongitude
        )
        XCTAssertEqual(atKaaba, 0.0, accuracy: 0.001)
    }

    func testDistanceMilesConversion() {
        let coord = CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)
        let km = QiblaCalculator.distanceToKaabaKilometers(from: coord)
        let miles = QiblaCalculator.distanceToKaabaMiles(from: coord)
        XCTAssertEqual(miles, km * 0.6213711922, accuracy: 0.1)
    }

    // MARK: - Angular Delta & Alignment Tests

    func testShortestAngularDeltaWrapAround() {
        // Crossing 0/360 clockwise
        XCTAssertEqual(QiblaCalculator.shortestAngularDelta(from: 355, to: 5), 10.0, accuracy: 0.001)
        // Crossing 0/360 counter-clockwise
        XCTAssertEqual(QiblaCalculator.shortestAngularDelta(from: 5, to: 355), -10.0, accuracy: 0.001)
        // Exact match
        XCTAssertEqual(QiblaCalculator.shortestAngularDelta(from: 58.5, to: 58.5), 0.0, accuracy: 0.001)
        // Opposite direction
        XCTAssertEqual(abs(QiblaCalculator.shortestAngularDelta(from: 0, to: 180)), 180.0, accuracy: 0.001)
    }

    func testAlignmentWithinThreeDegreesAndHysteresis() {
        // Enters aligned at <= 3.0°
        XCTAssertTrue(QiblaCalculator.isAligned(heading: 58.0, qiblaBearing: 58.5, wasAligned: false))
        XCTAssertTrue(QiblaCalculator.isAligned(heading: 61.5, qiblaBearing: 58.5, wasAligned: false))
        XCTAssertTrue(QiblaCalculator.isAligned(heading: 359.0, qiblaBearing: 1.5, wasAligned: false))

        // Does not enter aligned at 3.5°
        XCTAssertFalse(QiblaCalculator.isAligned(heading: 62.0, qiblaBearing: 58.5, wasAligned: false))

        // Stays aligned at 3.5° when already aligned (hysteresis <= 4.2°)
        XCTAssertTrue(QiblaCalculator.isAligned(heading: 62.0, qiblaBearing: 58.5, wasAligned: true))

        // Exits aligned above 4.2°
        XCTAssertFalse(QiblaCalculator.isAligned(heading: 63.0, qiblaBearing: 58.5, wasAligned: true))
    }

    func testCalibrationThreshold() {
        XCTAssertTrue(QiblaCalculator.needsCalibration(headingAccuracy: -1))
        XCTAssertTrue(QiblaCalculator.needsCalibration(headingAccuracy: 30))
        XCTAssertFalse(QiblaCalculator.needsCalibration(headingAccuracy: 25))
        XCTAssertFalse(QiblaCalculator.needsCalibration(headingAccuracy: 8))
    }

    func testCardinalDirectionsAndTurnGuidance() {
        XCTAssertEqual(QiblaCalculator.cardinalDirection(for: 0), "N")
        XCTAssertEqual(QiblaCalculator.cardinalDirection(for: 58.5), "NE")
        XCTAssertEqual(QiblaCalculator.cardinalDirection(for: 90), "E")
        XCTAssertEqual(QiblaCalculator.cardinalDirection(for: 180), "S")
        XCTAssertEqual(QiblaCalculator.cardinalDirection(for: 270), "W")
        XCTAssertEqual(QiblaCalculator.cardinalDirection(for: 355), "N")

        XCTAssertEqual(QiblaCalculator.turnGuidance(delta: 0.4, isAligned: true), "Facing Qibla")
        XCTAssertEqual(QiblaCalculator.turnGuidance(delta: 24.3, isAligned: false), "Turn right 24°")
        XCTAssertEqual(QiblaCalculator.turnGuidance(delta: -15.7, isAligned: false), "Turn left 16°")
    }

    func testDistanceFormatting() {
        XCTAssertTrue(QiblaCalculator.formattedDistance(kilometers: 10305, unit: .kilometers).hasSuffix("km"))
        XCTAssertTrue(QiblaCalculator.formattedDistance(kilometers: 10305, unit: .miles).hasSuffix("mi"))
    }
}
