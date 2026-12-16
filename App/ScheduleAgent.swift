import Foundation

/// Only invoked when scheduling is enabled or the user changes the schedule.
/// launchd can reopen a quit app. A foreground timer handles running instances.
actor ScheduleAgent {
    private let label = "com.keisha.dailyreader.mac.schedule"
    private let domain = "gui/\(getuid())"
    private var file: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/LaunchAgents/\(label).plist")
    }

    func apply(_ schedule: DailySchedule) throws {
        let fm = FileManager.default
        let desired = try schedule.launchAgent(application: Bundle.main.bundleURL, label: label)
        let loaded = try run(["print", "\(domain)/\(label)"]) == 0
        if schedule.enabled, loaded, (try? Data(contentsOf: file)) == desired { return }
        if loaded {
            guard try run(["bootout", "\(domain)/\(label)"]) == 0 else { throw AgentError() }
        }
        if schedule.enabled {
            try fm.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try desired.write(to: file, options: .atomic)
            guard try run(["bootstrap", domain, file.path]) == 0 else { throw AgentError() }
        } else if fm.fileExists(atPath: file.path) {
            try fm.removeItem(at: file)
        }
    }

    private struct AgentError: Error {}

    private func run(_ arguments: [String]) throws -> Int32 {
        let process = Process()
        process.executableURL = URL(filePath: "/bin/launchctl")
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus
    }
}
