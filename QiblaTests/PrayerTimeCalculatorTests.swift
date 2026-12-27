import CoreLocation
import XCTest
@testable import Qibla

final class PrayerTimeCalculatorTests: XCTestCase {
    func testPrayerTimesAreStrictlyOrderedForNewYork() throws {
        let tz = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12)))

        let nyc = CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)
        let schedule = PrayerTimeCalculator.calculate(
            for: date,
            coordinate: nyc,
            timeZone: tz,
            method: .isna,
            asrMethod: .standard
        )

        XCTAssertEqual(schedule.entries.count, 6)
        for idx in 0..<(schedule.entries.count - 1) {
            XCTAssertLessThan(
                schedule.entries[idx].time,
                schedule.entries[idx + 1].time,
                "\(schedule.entries[idx].name.rawValue) should be before \(schedule.entries[idx + 1].name.rawValue)"
            )
        }

        // Solar noon in NYC during DST in June is around 12:56 PM
        let dhuhrHour = calendar.component(.hour, from: schedule.entries[2].time)
        XCTAssertTrue((12...13).contains(dhuhrHour), "Expected Dhuhr around 12-13h, got \(dhuhrHour)")
    }

    func testHanafiAsrIsLaterThanStandardAsr() throws {
        let tz = try XCTUnwrap(TimeZone(identifier: "Asia/Riyadh"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 21, hour: 12)))
        let mecca = QiblaCalculator.kaabaCoordinate

        let standard = PrayerTimeCalculator.calculate(for: date, coordinate: mecca, timeZone: tz, method: .ummAlQura, asrMethod: .standard)
        let hanafi = PrayerTimeCalculator.calculate(for: date, coordinate: mecca, timeZone: tz, method: .ummAlQura, asrMethod: .hanafi)

        let standardAsr = try XCTUnwrap(standard.entries.first { $0.name == .asr }?.time)
        let hanafiAsr = try XCTUnwrap(hanafi.entries.first { $0.name == .asr }?.time)
        XCTAssertGreaterThan(hanafiAsr, standardAsr)
    }

    func testUmmAlQuraUses120MinutesForRamadanIsha() throws {
        let tz = try XCTUnwrap(TimeZone(identifier: "Asia/Riyadh"))
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = tz
        let ramadanDate = try XCTUnwrap(hijri.date(from: DateComponents(year: 1447, month: 9, day: 15, hour: 12)))
        let shawwalDate = try XCTUnwrap(hijri.date(from: DateComponents(year: 1447, month: 10, day: 15, hour: 12)))
        let mecca = QiblaCalculator.kaabaCoordinate

        let ramadanSchedule = PrayerTimeCalculator.calculate(for: ramadanDate, coordinate: mecca, timeZone: tz, method: .ummAlQura)
        let shawwalSchedule = PrayerTimeCalculator.calculate(for: shawwalDate, coordinate: mecca, timeZone: tz, method: .ummAlQura)

        let ramadanMaghrib = try XCTUnwrap(ramadanSchedule.entries.first { $0.name == .maghrib }?.time)
        let ramadanIsha = try XCTUnwrap(ramadanSchedule.entries.first { $0.name == .isha }?.time)
        XCTAssertEqual(ramadanIsha.timeIntervalSince(ramadanMaghrib), 120 * 60, accuracy: 1.0)

        let shawwalMaghrib = try XCTUnwrap(shawwalSchedule.entries.first { $0.name == .maghrib }?.time)
        let shawwalIsha = try XCTUnwrap(shawwalSchedule.entries.first { $0.name == .isha }?.time)
        XCTAssertEqual(shawwalIsha.timeIntervalSince(shawwalMaghrib), 90 * 60, accuracy: 1.0)
    }

    func testCityCatalogSearchAndNearest() {
        XCTAssertGreaterThanOrEqual(City.catalog.count, 50)
        XCTAssertTrue(City.search("London").contains { $0.id == "london" })
        XCTAssertTrue(City.search("Japan").contains { $0.id == "tokyo" })
        XCTAssertEqual(City.find(identifierOrName: "new-york")?.name, "New York")

        let nearParis = City.nearest(to: CLLocationCoordinate2D(latitude: 48.85, longitude: 2.35))
        XCTAssertEqual(nearParis?.id, "paris")
    }
}
