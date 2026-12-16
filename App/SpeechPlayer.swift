import AVFoundation
import SwiftUI

struct ReadingVoice: Identifiable, Hashable {
    let id: String
    let name: String
    let region: String
    let quality: Int

    init(_ voice: AVSpeechSynthesisVoice) {
        id = voice.identifier
        name = voice.name
        let code = Locale(identifier: voice.language).region?.identifier ?? ""
        region = Locale(identifier: "en_US").localizedString(forRegionCode: code) ?? voice.language
        quality = voice.quality.rawValue
    }

    var title: String {
        switch quality {
        case AVSpeechSynthesisVoiceQuality.premium.rawValue: return name + " (Premium)"
        case AVSpeechSynthesisVoiceQuality.enhanced.rawValue: return name + " (Enhanced)"
        default: return name
        }
    }

    static func available() -> [ReadingVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en-") }
            .map(ReadingVoice.init)
            .sorted { ($0.region, $0.name, -$0.quality) < ($1.region, $1.name, -$1.quality) }
    }

    static func preferred(in voices: [ReadingVoice]) -> ReadingVoice? {
        let local = voices.filter { $0.region == "United States" }
        return local.filter { $0.quality > 1 }.max { $0.quality < $1.quality }
            ?? voices.first { $0.id == AVSpeechSynthesisVoice(language: "en-US")?.identifier }
            ?? local.first ?? voices.first
    }
}

@MainActor
final class SpeechPlayer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    enum Mode { case idle, preview, reading, paused }

    @Published private(set) var mode = Mode.idle
    @Published private(set) var progress = 0.0
    @Published private(set) var message: String?
    private var synthesizer: AVSpeechSynthesizer?
    private var segments: [AVSpeechUtterance] = []
    private var length = 0

    var isReading: Bool { mode == .reading || mode == .paused }

    func play(_ items: [SpeechSegment], voiceID: String, speed: Double, preview: Bool = false) {
        stop()
        guard let voice = AVSpeechSynthesisVoice(identifier: voiceID) ?? AVSpeechSynthesisVoice(language: "en-US") else {
            message = "Install an English voice in System Settings under Accessibility."
            return
        }
        let speaker = AVSpeechSynthesizer()
        speaker.delegate = self
        synthesizer = speaker
        segments = items.filter { !$0.text.isEmpty }.map { part in
            let line = AVSpeechUtterance(string: part.text)
            line.voice = voice
            line.rate = AVSpeechUtteranceDefaultSpeechRate * Float(speed)
            line.postUtteranceDelay = part.pause
            return line
        }
        length = segments.reduce(0) { $0 + $1.speechString.utf16.count }
        guard length > 0 else { stop(); return }
        mode = preview ? .preview : .reading
        segments.forEach(speaker.speak)
    }

    func togglePause() {
        guard let speaker = synthesizer else { return }
        if mode == .paused {
            if speaker.continueSpeaking() { mode = .reading }
        } else if mode == .reading {
            if speaker.pauseSpeaking(at: .immediate) { mode = .paused }
        }
    }

    func stop() {
        synthesizer?.delegate = nil
        synthesizer?.stopSpeaking(at: .immediate)
        synthesizer = nil
        segments = []
        message = nil
        mode = .idle
        progress = 0
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            guard synthesizer === self.synthesizer, utterance === self.segments.last else { return }
            self.stop()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if synthesizer === self.synthesizer { self.stop() }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                      willSpeakRangeOfSpeechString range: NSRange,
                                      utterance: AVSpeechUtterance) {
        Task { @MainActor in
            guard synthesizer === self.synthesizer, self.length > 0,
                  let index = self.segments.firstIndex(where: { $0 === utterance }) else { return }
            let previous = self.segments[..<index].reduce(0) { $0 + $1.speechString.utf16.count }
            self.progress = min(1, Double(previous + NSMaxRange(range)) / Double(self.length))
        }
    }
}
