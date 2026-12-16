import AppKit
import Combine
import WidgetKit

@MainActor
final class ReaderModel: ObservableObject {
    @Published private(set) var day = ReadingDay()
    @Published private(set) var reading: DailyReading?
    @Published private(set) var loading = false
    @Published private(set) var pictureRevision = 0
    @Published private(set) var loadError: String?
    @Published private(set) var schedule: DailySchedule
    @Published private(set) var scheduleError: String?
    @Published private(set) var voices: [ReadingVoice]
    @Published var voiceID: String { didSet { settings.set(voiceID, forKey: "voiceID") } }
    @Published var speed: Double { didSet { settings.set(speed, forKey: "speed") } }

    let player = SpeechPlayer()
    private let settings = UserDefaults.standard
    private let agent = ScheduleAgent()
    private var timer: Timer?
    private var observations = Set<AnyCancellable>()
    private var loadTask: Task<Void, Never>?
    private var playWhenReady = false
    private var timeZone = TimeZone.current

    var voice: ReadingVoice? { voices.first { $0.id == voiceID } }
    var hasToday: Bool { reading?.day == day }
    var displayedDay: ReadingDay { reading?.day ?? day }

    init() {
        let stored = settings.data(forKey: "schedule")
        schedule = stored.flatMap { try? JSONDecoder().decode(DailySchedule.self, from: $0) } ?? DailySchedule()
        let available = ReadingVoice.available()
        voices = available
        let savedVoice = settings.string(forKey: "voiceID")
        voiceID = (available.first { $0.id == savedVoice } ?? ReadingVoice.preferred(in: available))?.id ?? ""
        speed = min(1.4, max(0.75, settings.object(forKey: "speed") as? Double ?? 0.95))

        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .merge(with: NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange),
                   NotificationCenter.default.publisher(for: .NSCalendarDayChanged),
                   NotificationCenter.default.publisher(for: .NSSystemClockDidChange))
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.checkClock() }
            .store(in: &observations)

        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                self?.reloadVoices()
                self?.checkClock()
            }
            .store(in: &observations)

        if schedule.enabled { updateAgent() }
        load()
        checkClock(coldStart: !CommandLine.arguments.contains("--daily-reading"))
    }

    func reloadVoices() {
        let current = ReadingVoice.available()
        if voices != current {
            voices = current
            if voice == nil { voiceID = ReadingVoice.preferred(in: current)?.id ?? "" }
        }
    }

    func load(refresh: Bool = false) {
        loadTask?.cancel()
        let target = day
        loadError = nil
        loading = true
        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await ReadingStore.shared.reading(for: target, refresh: refresh)
                guard !Task.isCancelled, target == self.day else { return }
                self.reading = result
                if refresh {
                    self.pictureRevision += 1
                    WidgetCenter.shared.reloadAllTimelines()
                }
            } catch {
                let cached = await ReadingStore.shared.cached()
                guard !Task.isCancelled, target == self.day else { return }
                self.reading = cached
                let detail = error as? ReadingFailure
                if let cached {
                    self.loadError = cached.day == target
                        ? "Couldn’t refresh. Showing today’s saved reading."
                        : "Couldn’t load today’s text. Showing the last saved reading."
                } else {
                    self.loadError = detail?.errorDescription ?? "Check your internet connection and try again."
                }
            }
            self.loading = false
            if self.playWhenReady, self.hasToday { self.read() }
            self.playWhenReady = false
            // Upgrade a pre-picture cache in the background, after speech
            // has started. An offline upgrade leaves the saved text intact.
            if self.hasToday, self.reading?.articles == nil, !refresh,
               let updated = try? await ReadingStore.shared.reading(for: target, refresh: true),
               !Task.isCancelled, target == self.day {
                self.reading = updated
            }
        }
    }

    func readToday() {
        checkClock()
        guard !hasToday else {
            read()
            return
        }
        playWhenReady = true
        if !loading { load() }
    }

    func read() {
        guard let reading else { return }
        player.play(SpeechText.segments(reading), voiceID: voiceID, speed: speed)
    }

    func preview() {
        if player.mode == .preview { player.stop(); return }
        guard let voice, !player.isReading else { return }
        let text = "Hello! I’m \(voice.name). This is how I’ll read the daily text and commentary."
        player.play([SpeechSegment(text: text, pause: 0)], voiceID: voiceID, speed: speed, preview: true)
    }

    func setSchedule(_ newValue: DailySchedule) {
        guard schedule != newValue else { return }
        schedule = newValue
        settings.set(try? JSONEncoder().encode(schedule), forKey: "schedule")
        settings.set(Date(), forKey: "armedAt")
        playWhenReady = false
        if schedule.enabled || scheduleError != nil || settings.bool(forKey: "agentRequested") {
            updateAgent()
        }
        armTimer()
    }

    func updateAgent() {
        scheduleError = nil
        let requested = schedule
        if requested.enabled { settings.set(true, forKey: "agentRequested") }
        Task {
            do {
                try await agent.apply(requested)
                if schedule == requested { settings.set(requested.enabled, forKey: "agentRequested") }
            } catch {
                guard schedule == requested else { return }
                scheduleError = requested.enabled
                    ? "Keep the app open. macOS couldn’t enable background launches."
                    : "macOS couldn’t remove the background launch. Playback is off."
            }
        }
    }

    private func checkClock(coldStart: Bool = false) {
        let now = Date()
        let localDay = ReadingDay(now)
        if localDay != day {
            day = localDay
            reading = nil
            load()
        }

        // Never start an earlier missed reading on an ordinary manual launch.
        // A wake notification and a launchd trigger may arrive together.
        if coldStart || timeZone != .current {
            timeZone = .current
            settings.set(now, forKey: "armedAt")
        }
        if schedule.isDue(at: now, armedAt: settings.object(forKey: "armedAt") as? Date ?? now,
                          lastPlayed: settings.object(forKey: "lastPlayed") as? Date) {
            settings.set(now, forKey: "lastPlayed")
            if hasToday {
                if !player.isReading { read() }
            } else {
                playWhenReady = true
                if !loading { load() }
            }
        }
        armTimer()
    }

    private func armTimer() {
        timer?.invalidate()
        let now = Date()
        let midnight = Calendar.current.dateInterval(of: .day, for: now)!.end
        let fire = schedule.enabled ? min(schedule.next(after: now), midnight) : midnight
        let next = Timer(fire: fire, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.checkClock() }
        }
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }
}
