import SwiftUI

@main
struct DailyReaderApp: App {
    @StateObject private var model = ReaderModel()

    var body: some Scene {
        Window("Daily Reader", id: "reader") {
            ReaderView(model: model, player: model.player)
                .onOpenURL { url in
                    guard url.absoluteString.lowercased() == "dailytextreader://read-today" else { return }
                    model.readToday()
                }
        }
        .defaultSize(width: 1040, height: 770)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Reading") {
                PlaybackMenu(model: model, player: model.player)
                Divider()
                Button("Refresh") { model.load(refresh: true) }.keyboardShortcut("r")
            }
        }

        MenuBarExtra {
            ReaderMenu(model: model, player: model.player)
        } label: {
            MenuIcon(player: model.player)
        }
    }
}

private struct MenuIcon: View {
    @ObservedObject var player: SpeechPlayer
    var body: some View {
        Image(systemName: player.mode == .idle ? "book" : player.mode == .paused ? "pause.circle" : "waveform")
            .accessibilityLabel("Daily Reader")
    }
}

private struct ReaderMenu: View {
    @ObservedObject var model: ReaderModel
    @ObservedObject var player: SpeechPlayer
    @Environment(\.openWindow) var openWindow

    var body: some View {
        Text(model.displayedDay.heading)
        if let reference = model.reading?.reference { Text(reference) }
        if let status = player.message ?? model.loadError { Text(status) }
        Divider()
        PlaybackMenu(model: model, player: player)
        Divider()
        Button("Open Daily Reader") {
            openWindow(id: "reader")
            NSApp.activate(ignoringOtherApps: true)
        }.keyboardShortcut("o")
        Button("Quit Daily Reader") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}

private struct PlaybackMenu: View {
    @ObservedObject var model: ReaderModel
    @ObservedObject var player: SpeechPlayer

    var body: some View {
        if player.isReading {
            Button(player.mode == .paused ? "Resume" : "Pause") { player.togglePause() }
                .keyboardShortcut(.space, modifiers: [])
        } else if player.mode == .idle {
            Button("Read Aloud Now") { model.read() }
                .disabled(model.reading == nil)
                .keyboardShortcut(.space, modifiers: [])
        }
        if player.mode != .idle {
            Button("Stop") { player.stop() }.keyboardShortcut(".")
        }
    }
}
