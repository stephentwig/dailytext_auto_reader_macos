import SwiftUI

struct ArticlePictures: View {
    let reference: WatchtowerReference
    let refresh: Bool
    @State private var article: WatchtowerArticle?
    @State private var failed = false
    @State private var attempt = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Divider()
            Link(destination: reference.url) {
                VStack(alignment: .leading, spacing: 5) {
                    Label("From The Watchtower", systemImage: "book.pages")
                        .font(.callout.weight(.semibold))
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(article.map { $0.title.isEmpty ? reference.citation : $0.title } ?? reference.citation)
                            .font(.system(size: 18, weight: .semibold, design: .serif))
                            .fixedSize(horizontal: false, vertical: true)
                        Image(systemName: "arrow.up.right").font(.caption.bold())
                    }
                }
                .foregroundStyle(Color.readerAccent)
            }
            .help("Open the referenced Watchtower article")
            if let article {
                ForEach(article.pictures) { picture in
                    ArticleFigure(picture: picture, refresh: refresh || attempt > 0)
                }
            } else if failed {
                HStack {
                    Text("Couldn’t load the article pictures.")
                    Button("Try again") { attempt += 1 }
                }.foregroundStyle(Color.readerMuted)
            } else {
                ProgressView("Loading article pictures…").controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 28).padding(.bottom, 24)
        .task(id: attempt) {
            failed = false
            do {
                article = try await ArticleLoader.article(reference, refresh: refresh || attempt > 0)
            } catch {
                if !Task.isCancelled { failed = true }
            }
        }
    }
}

private struct ArticleFigure: View {
    let picture: ArticlePicture
    let refresh: Bool
    @State private var image: NSImage?
    @State private var failed = false
    @State private var attempt = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let image {
                Image(nsImage: image)
                    .resizable().scaledToFit()
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityLabel(picture.description.isEmpty ? "Article picture" : picture.description)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(Color.canvas)
                    if failed {
                        Button("Retry picture") { attempt += 1 }
                    } else {
                        ProgressView().controlSize(.small)
                    }
                }.aspectRatio(16/9, contentMode: .fit)
            }
            if !picture.caption.isEmpty {
                Text(picture.caption).font(.system(size: 14)).lineSpacing(3)
                    .foregroundStyle(Color.readerMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
        }
        .task(id: attempt) {
            guard image == nil else { return }
            failed = false
            do {
                let data = try await ArticleLoader.image(picture.url, refresh: refresh || attempt > 0)
                guard let result = NSImage(data: data), result.isValid else { throw ReadingFailure.invalidPage }
                image = result
            } catch {
                if !Task.isCancelled { failed = true }
            }
        }
    }
}
