import XCTest

final class ScheduleTests: XCTestCase {
    let schedule = DailySchedule(enabled: true)
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }

    func date(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    func testNextLocalAlarm() {
        XCTAssertEqual(schedule.next(after: date(12, 15, 6, 59), calendar: calendar), date(12, 15, 7))
        XCTAssertEqual(schedule.next(after: date(12, 15, 7), calendar: calendar), date(12, 16, 7))
        XCTAssertEqual(schedule.next(after: date(3, 7, 23), calendar: calendar), date(3, 8, 7))
        XCTAssertEqual(schedule.next(after: date(10, 31, 23), calendar: calendar), date(11, 1, 7))
        let skipped = DailySchedule(enabled: true, hour: 2, minute: 30)
        XCTAssertEqual(skipped.next(after: date(3, 8, 0), calendar: calendar), date(3, 8, 3))
    }

    func testWakeAndDuplicateDelivery() {
        let armed = date(12, 14, 18)
        func due(_ time: Date, last: Date? = nil, armedAt: Date? = nil) -> Bool {
            schedule.isDue(at: time, armedAt: armedAt ?? armed, lastPlayed: last, calendar: calendar)
        }
        XCTAssertFalse(due(date(12, 15, 6, 59)))
        XCTAssertTrue(due(date(12, 15, 7)))
        XCTAssertTrue(due(date(12, 15, 10)))
        XCTAssertFalse(due(date(12, 15, 10), last: date(12, 15, 7)))
        XCTAssertFalse(due(date(12, 15, 10), armedAt: date(12, 15, 8)))
        XCTAssertFalse(DailySchedule().isDue(at: date(12, 15, 10), armedAt: armed, lastPlayed: nil, calendar: calendar))
    }

    func testBackgroundLaunch() throws {
        let app = URL(filePath: "/Applications/Daily Reader.app")
        let data = try schedule.launchAgent(application: app, label: "test.schedule")
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        XCTAssertEqual(plist?["StartCalendarInterval"] as? [String: Int], ["Hour": 7, "Minute": 0])
        XCTAssertEqual(plist?["ProgramArguments"] as? [String], ["/usr/bin/open", "-g", "-j", app.path, "--args", "--daily-reading"])
    }
}
