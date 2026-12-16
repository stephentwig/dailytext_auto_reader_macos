import Foundation

struct DailySchedule: Equatable, Codable {
    var enabled = false
    var hour = 7
    var minute = 0

    func scheduledTime(on date: Date, calendar: Calendar = .current) -> Date {
        // Use the first occurrence during a fall-back and the first valid
        // minute after a spring-forward gap.
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date,
                      matchingPolicy: .nextTime, repeatedTimePolicy: .first)!
    }

    func next(after now: Date, calendar: Calendar = .current) -> Date {
        let today = scheduledTime(on: now, calendar: calendar)
        if now < today { return today }
        return scheduledTime(on: calendar.date(byAdding: .day, value: 1, to: now)!, calendar: calendar)
    }

    func isDue(at now: Date, armedAt: Date, lastPlayed: Date?, calendar: Calendar = .current) -> Bool {
        let target = scheduledTime(on: now, calendar: calendar)
        return enabled && target > armedAt && target <= now && (lastPlayed == nil || lastPlayed! < target)
    }

    func launchAgent(application: URL, label: String) throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: [
            "Label": label,
            "ProgramArguments": ["/usr/bin/open", "-g", "-j", application.path, "--args", "--daily-reading"],
            "StartCalendarInterval": ["Hour": hour, "Minute": minute],
            "ProcessType": "Background"
        ], format: .xml, options: 0)
    }
}
