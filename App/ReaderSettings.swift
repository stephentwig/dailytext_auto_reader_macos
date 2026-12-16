import SwiftUI

struct ReaderSettings: View {
    @ObservedObject var model: ReaderModel
    @ObservedObject var player: SpeechPlayer
    @State private var changingTime = false
    @State private var draftTime = Date()
    @State private var widgetHelp = false
    @State private var siriHelp = false
    @State private var choosingVoice = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                schedule
                voice
                widget
                siri
            }.padding(.bottom, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
    }

    private func heading(_ title: String, symbol: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol).font(.system(size: 17, weight: .medium))
                .foregroundStyle(Color.readerAccent)
            Text(title).font(.system(size: 16, weight: .semibold))
        }
    }

    private var schedule: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                heading("Daily schedule", symbol: "alarm")
                Spacer()
                Toggle("Read aloud every day", isOn: Binding(get: { model.schedule.enabled }, set: { value in
                    var schedule = model.schedule
                    schedule.enabled = value
                    model.setSchedule(schedule)
                }))
                .toggleStyle(.switch).labelsHidden().controlSize(.regular)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Read aloud every day at").foregroundStyle(Color.readerMuted)
                Button {
                    draftTime = model.schedule.scheduledTime(on: .now)
                    changingTime = true
                } label: {
                    HStack {
                        Text(model.schedule.scheduledTime(on: .now), format: .dateTime.hour().minute())
                            .font(.system(size: 32, weight: .medium, design: .rounded)).monospacedDigit()
                        Spacer()
                        Image(systemName: "pencil")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(width: 32, height: 32)
                            .background(Color.tintSurface, in: Circle())
                    }
                    .foregroundStyle(Color.readerAccent).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Change reading time")
                .popover(isPresented: $changingTime) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Reading time").font(.headline)
                        DatePicker("Reading time", selection: $draftTime, displayedComponents: .hourAndMinute)
                            .labelsHidden().datePickerStyle(.field).controlSize(.large)
                        HStack {
                            Button("Cancel") { changingTime = false }.keyboardShortcut(.cancelAction)
                            Spacer()
                            Button("Save") {
                                let parts = Calendar.current.dateComponents([.hour, .minute], from: draftTime)
                                var schedule = model.schedule
                                schedule.hour = parts.hour ?? 7
                                schedule.minute = parts.minute ?? 0
                                model.setSchedule(schedule)
                                changingTime = false
                            }.keyboardShortcut(.defaultAction)
                        }
                    }.padding(18).frame(width: 220)
                }
            }
            if let warning = model.scheduleError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(warning).font(.callout).foregroundStyle(Color.readerMuted)
                    Button("Try again") { model.updateAgent() }
                }
            } else if model.schedule.enabled {
                Label("Plays in the background, even after you quit. If asleep, your Mac plays it on wake.",
                      systemImage: "moon")
                    .font(.callout).foregroundStyle(Color.readerMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }.padding(20).card()
    }

    private func countryLabel(_ country: String) -> some View {
        Text(country)
            .font(.system(size: 10, weight: .semibold))
            .textCase(.uppercase)
            .tracking(0.7)
            .foregroundStyle(Color.readerMuted)
    }

    private var voice: some View {
        VStack(alignment: .leading, spacing: 18) {
            heading("Reading voice", symbol: "waveform")
            Button { choosingVoice = true } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(model.voice?.title ?? "No English voice")
                            .font(.system(size: 15, weight: .medium)).lineLimit(1)
                        if let voice = model.voice {
                            countryLabel(voice.region)
                        } else {
                            Text("Check System Settings")
                                .font(.system(size: 12)).foregroundStyle(Color.readerMuted)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").foregroundStyle(Color.readerMuted)
                }
                .padding(.horizontal, 14).frame(height: 60).contentShape(Rectangle())
                .background(Color.canvas, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.rule))
            }
            .buttonStyle(.plain)
            .popover(isPresented: $choosingVoice) {
                let voices = Dictionary(grouping: model.voices, by: \.region)
                List {
                    ForEach(voices.keys.sorted(), id: \.self) { region in
                        Section {
                            ForEach(voices[region] ?? []) { voice in
                                Button {
                                    model.voiceID = voice.id
                                    choosingVoice = false
                                } label: {
                                    HStack {
                                        Text(voice.title)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Color.readerInk)
                                        Spacer()
                                        if voice.id == model.voiceID {
                                            Image(systemName: "checkmark").foregroundStyle(Color.readerAccent)
                                        }
                                    }.padding(.vertical, 5).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        } header: {
                            countryLabel(region)
                        }
                    }
                }.frame(width: 264, height: 360)
            }
            .accessibilityValue(model.voice?.title ?? "Unavailable")
            .accessibilityLabel("Reading voice")
            .disabled(player.mode != .idle)
            VStack(spacing: 6) {
                HStack {
                    Text("Reading speed").fontWeight(.medium)
                    Spacer()
                    Text(String(format: "%.2f×", model.speed))
                        .monospacedDigit().fontWeight(.semibold).foregroundStyle(Color.readerAccent)
                }
                Slider(value: $model.speed, in: 0.75...1.4, step: 0.05)
                    .accessibilityLabel("Reading speed")
                    .disabled(player.mode != .idle)
                HStack {
                    Text("0.75×")
                    Spacer()
                    Text("1.40×")
                }.font(.caption).foregroundStyle(Color.readerMuted)
            }
            Button { model.preview() } label: {
                Label(player.mode == .preview ? "Stop preview" : "Preview voice",
                      systemImage: player.mode == .preview ? "stop.fill" : "speaker.wave.2")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(ReaderButton())
            .disabled(player.isReading || model.voice == nil)
            .opacity(player.isReading || model.voice == nil ? 0.5 : 1)
        }.padding(20).card()
    }

    private var siri: some View {
        Button { siriHelp = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "mic")
                    .font(.system(size: 21)).foregroundStyle(Color.readerAccent)
                    .frame(width: 42, height: 42)
                    .background(Color.tintSurface, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Read with Siri").font(.system(size: 14, weight: .semibold))
                    Text("Shortcut setup").foregroundStyle(Color.readerMuted)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.callout).foregroundStyle(Color.readerMuted)
            }.padding(18).contentShape(Rectangle())
        }
        .buttonStyle(.plain).card()
        .sheet(isPresented: $siriHelp) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Read with Siri").font(.title2.bold())
                Text("“Hey Siri, read me the daily text.”")
                    .font(.system(size: 21, design: .serif)).foregroundStyle(Color.verseInk)
                    .padding(18).frame(maxWidth: .infinity)
                    .background(Color.tintSurface, in: RoundedRectangle(cornerRadius: 16))
                Text("If the shortcut isn’t already in your library, set it up once on this Mac.")
                Text("1. Create a new shortcut in Shortcuts.\n\n2. Add **Open URLs** and enter **dailytextreader://read-today**.\n\n3. Name it **Read me the daily text**.").textSelection(.enabled)
                Text("Siri uses the shortcut name. The reading uses your selected voice and speed.")
                    .foregroundStyle(Color.readerMuted)
                HStack {
                    Link("Open Shortcuts", destination: URL(string: "shortcuts://")!)
                    Spacer()
                    Button("Done") { siriHelp = false }.keyboardShortcut(.defaultAction)
                }
            }.padding(26).frame(width: 410)
        }
    }

    private var widget: some View {
        Button { widgetHelp = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "rectangle.3.group")
                    .font(.system(size: 21))
                    .foregroundStyle(Color.readerAccent)
                    .frame(width: 42, height: 42)
                    .background(Color.tintSurface, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Desktop widget").font(.system(size: 14, weight: .semibold))
                    Text("How to add it").foregroundStyle(Color.readerMuted)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.callout).foregroundStyle(Color.readerMuted)
            }.padding(18).contentShape(Rectangle())
        }
        .buttonStyle(.plain).card()
        .sheet(isPresented: $widgetHelp) {
            VStack(alignment: .leading, spacing: 18) {
                Text("Add the Daily Text widget").font(.title2.bold())
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("Daily text", systemImage: "book.fill").fontWeight(.semibold)
                        Spacer()
                        Image(systemName: "arrow.clockwise")
                    }.foregroundStyle(Color.readerAccent)
                    Text(model.displayedDay.heading).font(.headline)
                    Text(model.reading?.scripture ?? "Today’s scripture and reference")
                        .font(.system(.body, design: .serif))
                }
                .padding(18).background(Color.tintSurface, in: RoundedRectangle(cornerRadius: 18))
                Text("1. Control-click the desktop and choose Edit Widgets.\n\n2. Search for Daily Reader or Daily Text.\n\n3. Drag your preferred size onto the desktop and click Done.")
                Text("Click the widget to open the app, or use the refresh arrow to reload the text.")
                    .foregroundStyle(Color.readerMuted)
                HStack { Spacer(); Button("Done") { widgetHelp = false }.keyboardShortcut(.defaultAction) }
            }.padding(26).frame(width: 400)
        }
    }
}
