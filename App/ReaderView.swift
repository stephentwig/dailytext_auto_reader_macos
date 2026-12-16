import SwiftUI

extension Color {
    static func readerColor(_ light: UInt, _ dark: UInt) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let rgb = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }

    static let readerAccent = readerColor(0x684499, 0xcdb4ff)
    static let readerAction = readerColor(0x674299, 0xbfa7ef)
    static let onAction = readerColor(0xffffff, 0x281a3e)
    static let readerInk = readerColor(0x282132, 0xf2edf7)
    static let verseInk = readerColor(0x3c2455, 0xe3d5ff)
    static let readerMuted = readerColor(0x6f6879, 0xbfb7ca)
    static let surface = readerColor(0xffffff, 0x29262f)
    static let canvas = readerColor(0xf6f4f8, 0x1c1a20)
    static let tintSurface = readerColor(0xf3eef9, 0x3b324b)
    static let rule = readerColor(0xe9e4ec, 0x423d49)
}

extension View {
    func card() -> some View {
        self.background(Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.rule, lineWidth: 1))
            .shadow(color: .black.opacity(0.025), radius: 6, y: 2)
    }
}

struct ReaderButton: ButtonStyle {
    var primary = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(primary ? Color.onAction : Color.readerAccent)
            .padding(.horizontal, 18)
            .frame(height: 42)
            .background(primary ? Color.readerAction : Color.tintSurface, in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct ReaderView: View {
    @ObservedObject var model: ReaderModel
    @ObservedObject var player: SpeechPlayer
    @AppStorage("readingSize") private var readingSize = 16.0
    @State private var showingSize = false
    @State private var showingInfo = false

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ReadingHeader(day: model.displayedDay, isToday: model.reading == nil || model.hasToday)
                        if let reading = model.reading {
                            article(reading)
                            ForEach(reading.articles ?? []) { reference in
                                ArticlePictures(reference: reference, refresh: model.pictureRevision > 0)
                                    .id(model.pictureRevision)
                            }
                        } else {
                            placeholder
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .id(model.displayedDay.key)
                Divider()
                playback
            }
            .card()
            .frame(minWidth: 480, maxWidth: 800)
            ReaderSettings(model: model, player: player)
                .frame(width: 300)
        }
        .padding(.horizontal, 24).padding(.top, 10).padding(.bottom, 24)
        .frame(minWidth: 860, maxWidth: .infinity, minHeight: 620, maxHeight: .infinity, alignment: .top)
        .background(Color.canvas.ignoresSafeArea())
        .foregroundStyle(Color.readerInk)
        .tint(Color.readerAccent)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { showingSize.toggle() } label: {
                    Label("Text size", systemImage: "textformat.size")
                }
                .help("Text size")
                .popover(isPresented: $showingSize) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Text size").font(.headline)
                        HStack {
                            Text("A").font(.system(size: 12))
                            Slider(value: $readingSize, in: 14...24, step: 1)
                                .accessibilityLabel("Text size")
                            Text("A").font(.system(size: 22))
                        }
                        Button("Reset to default") { readingSize = 16 }
                    }.padding(18).frame(width: 240)
                }
                Button { model.load(refresh: true) } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                        .symbolEffect(.pulse, isActive: model.loading)
                }
                .help("Refresh today’s reading (⌘R)").disabled(model.loading)
                Button { showingInfo.toggle() } label: {
                    Label("About", systemImage: "info.circle")
                }
                .help("About Daily Reader")
                .popover(isPresented: $showingInfo) { AboutReader() }
            }
        }
    }

    private func article(_ reading: DailyReading) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let error = model.loadError {
                Label(error, systemImage: "wifi.exclamationmark")
                    .font(.callout).foregroundStyle(Color.readerMuted).padding(.bottom, 16)
            }
            Text(reading.verse)
                .font(.system(size: readingSize + 8, weight: .medium, design: .serif))
                .lineSpacing(4)
                .foregroundStyle(Color.verseInk)
                .fixedSize(horizontal: false, vertical: true)
            if let reference = reading.reference {
                Text("— \(reference)")
                    .font(.system(size: readingSize - 1, weight: .semibold))
                    .foregroundStyle(Color.readerAccent).padding(.top, 10)
            }
            Rectangle().fill(Color.rule).frame(height: 1).padding(.vertical, 21)
            Text("Commentary").font(.system(size: readingSize + 1, weight: .semibold))
                .padding(.bottom, 10)
            Text(reading.commentary).font(.system(size: readingSize))
                .lineSpacing(6).fixedSize(horizontal: false, vertical: true)
        }
        .textSelection(.enabled)
        .padding(.horizontal, 28).padding(.vertical, 24)
    }

    private var placeholder: some View {
        VStack(spacing: 16) {
            if model.loading {
                ProgressView()
                Text("Loading today’s reading…").foregroundStyle(Color.readerMuted)
            } else {
                Image(systemName: "book.closed").font(.largeTitle).foregroundStyle(Color.readerAccent)
                Text("Couldn’t load today’s reading").font(.title3.bold())
                Text(model.loadError ?? "Please try again.").foregroundStyle(Color.readerMuted)
                Button("Try again") { model.load(refresh: true) }.buttonStyle(ReaderButton())
            }
        }
        .frame(maxWidth: .infinity, minHeight: 250)
        .multilineTextAlignment(.center).padding()
    }

    private var playback: some View {
        VStack(spacing: 12) {
            if let message = player.message {
                Text(message).foregroundStyle(Color.readerMuted)
            }
            if player.isReading {
                ProgressView(value: player.progress).progressViewStyle(.linear)
                    .accessibilityLabel("Reading progress")
            }
            HStack(spacing: 12) {
                if player.isReading {
                    Button { player.togglePause() } label: {
                        Label(player.mode == .paused ? "Resume" : "Pause",
                              systemImage: player.mode == .paused ? "play.fill" : "pause.fill")
                    }.buttonStyle(ReaderButton(primary: true))
                    Button { player.stop() } label: {
                        Label("Stop", systemImage: "stop.fill")
                    }.buttonStyle(ReaderButton())
                    Spacer()
                    Text(player.mode == .paused ? "Paused" : "Reading aloud")
                        .font(.callout).foregroundStyle(Color.readerMuted)
                } else {
                    Button { model.read() } label: {
                        Label("Read aloud now", systemImage: "play.fill").padding(.horizontal, 6)
                    }
                    .buttonStyle(ReaderButton(primary: true))
                    .disabled(model.reading == nil).opacity(model.reading == nil ? 0.45 : 1)
                    .help("Read aloud (Space)")
                    Spacer()
                    Link(destination: model.displayedDay.source) {
                        HStack(spacing: 5) {
                            Text("wol.jw.org")
                            Image(systemName: "arrow.up.right").font(.caption.bold())
                        }.foregroundStyle(Color.readerMuted)
                    }.help("Open this reading in Watchtower Online Library")
                }
            }
        }
        .padding(.horizontal, 26).padding(.vertical, 16)
    }
}

private struct ReadingHeader: View {
    private static let artwork = Bundle.main.url(forResource: "Reading", withExtension: "png")
        .flatMap(NSImage.init(contentsOf:)) ?? NSImage()

    @Environment(\.colorScheme) private var scheme
    let day: ReadingDay
    let isToday: Bool

    var body: some View {
        ZStack(alignment: .leading) {
            Color.readerColor(0xfff0dc, 0x352b40)
            GeometryReader { geo in
                let base = Color.readerColor(0xfff0dc, 0x352b40)
                Image(nsImage: Self.artwork)
                    .resizable()
                    .renderingMode(.original)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: min(geo.size.width * 0.57, 350), height: geo.size.height)
                    .clipped()
                    .colorMultiply(scheme == .dark ? Color(red: 0.87, green: 0.78, blue: 0.93) : .white)
                    .overlay {
                        LinearGradient(stops: [
                            .init(color: base, location: 0),
                            .init(color: base.opacity(scheme == .dark ? 0.15 : 0), location: 0.24),
                            .init(color: base.opacity(0), location: 0.6)
                        ], startPoint: .leading, endPoint: .trailing)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 9) {
                Text(isToday ? "TODAY’S READING" : "SAVED READING")
                    .font(.system(size: 11, weight: .bold)).tracking(1.5)
                    .foregroundStyle(Color.readerAccent)
                Text(day.heading.replacingOccurrences(of: ", ", with: ",\n"))
                    .font(.system(size: 32, weight: .semibold, design: .serif))
                    .lineLimit(2).minimumScaleFactor(0.74).foregroundStyle(Color.verseInk)
            }
            .padding(.leading, 28)
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerRelativeFrame(.horizontal) { length, _ in length * 0.48 }
        }
        .frame(height: 154).clipped()
    }
}

private struct AboutReader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                Text("Daily Reader").font(.title2.bold())
            }
            Text("Daily Reader retrieves the English scripture and commentary from Watchtower Online Library. New readings require internet access. Speech uses your Mac’s installed voices.")
            Text("The latest reading and your preferences are saved on this Mac. Daily Reader is independent and is not affiliated with or endorsed by Jehovah’s Witnesses.")
            Link("Watchtower Online Library", destination: URL(string: "https://wol.jw.org")!)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(20).frame(width: 340)
    }
}
