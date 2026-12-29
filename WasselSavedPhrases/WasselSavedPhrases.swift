import Foundation
import SwiftUI
import WidgetKit

private enum WidgetPalette {
    static let cream = Color(red: 250 / 255, green: 249 / 255, blue: 245 / 255)
    static let card = Color(red: 255 / 255, green: 254 / 255, blue: 251 / 255)
    static let highlight = Color(red: 238 / 255, green: 244 / 255, blue: 250 / 255)
    static let maroon = Color(red: 109 / 255, green: 34 / 255, blue: 57 / 255)
    static let green = Color(red: 76 / 255, green: 119 / 255, blue: 91 / 255)
    static let border = Color(red: 222 / 255, green: 218 / 255, blue: 211 / 255)
}

private struct WidgetPhrase: Decodable, Identifiable {
    let id: UUID
    let text: String
    let categoryIcon: String
}

private struct SavedPhrasesEntry: TimelineEntry {
    let date: Date
    let phrases: [WidgetPhrase]
}

private struct SavedPhrasesProvider: TimelineProvider {
    private let appGroupIdentifier = "group.com.shahadalsomali.Wassel"
    private let phrasesKey = "savedPhrasesForWidget"

    func placeholder(in context: Context) -> SavedPhrasesEntry {
        SavedPhrasesEntry(date: .now, phrases: [
            WidgetPhrase(id: UUID(), text: "هل تمر الحافلة من هنا؟", categoryIcon: "bus.fill"),
            WidgetPhrase(id: UUID(), text: "أريد قهوة بدون سكر", categoryIcon: "cup.and.saucer.fill"),
            WidgetPhrase(id: UUID(), text: "أريد قائمة الطعام", categoryIcon: "fork.knife")
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (SavedPhrasesEntry) -> Void) {
        completion(SavedPhrasesEntry(date: .now, phrases: loadPhrases()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SavedPhrasesEntry>) -> Void) {
        let entry = SavedPhrasesEntry(date: .now, phrases: loadPhrases())
        completion(Timeline(entries: [entry], policy: .never))
    }

    private func loadPhrases() -> [WidgetPhrase] {
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier),
              let data = defaults.data(forKey: phrasesKey),
              let phrases = try? JSONDecoder().decode([WidgetPhrase].self, from: data) else {
            return []
        }
        return phrases
    }
}

private struct SavedPhrasesEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SavedPhrasesEntry

    private var visiblePhrases: [WidgetPhrase] {
        let limit: Int
        switch family {
        case .systemSmall:
            limit = 2
        case .systemMedium:
            limit = 3
        default:
            limit = 6
        }
        return Array(entry.phrases.prefix(limit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 8 : 10) {
            header

            if visiblePhrases.isEmpty {
                emptyState
            } else {
                VStack(spacing: family == .systemSmall ? 6 : 8) {
                    ForEach(Array(visiblePhrases.enumerated()), id: \.element.id) { index, phrase in
                        phraseRow(phrase, isHighlighted: index == 0)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, family == .systemSmall ? 11 : 15)
        .padding(.top, family == .systemSmall ? 12 : 8)
        .padding(.bottom, 10)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "bookmark.fill")
                .font(.system(size: family == .systemSmall ? 13 : 15, weight: .semibold))
                .foregroundStyle(WidgetPalette.maroon)
                .frame(width: family == .systemSmall ? 26 : 30,
                       height: family == .systemSmall ? 26 : 30)
                .background(WidgetPalette.maroon.opacity(0.09), in: RoundedRectangle(cornerRadius: 9))

            Text("المحفوظات")
                .font(family == .systemSmall ? .subheadline.weight(.bold) : .headline.weight(.bold))
                .foregroundStyle(WidgetPalette.maroon)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 4)

            if family != .systemSmall {
                Text("وصل")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(WidgetPalette.maroon)
            }

            Circle()
                .fill(WidgetPalette.green)
                .frame(width: 7, height: 7)
        }
    }

    @ViewBuilder
    private func phraseRow(_ phrase: WidgetPhrase, isHighlighted: Bool) -> some View {
        HStack(spacing: family == .systemSmall ? 6 : 9) {
            Image(systemName: phrase.categoryIcon)
                .font(.system(size: family == .systemSmall ? 12 : 15, weight: .semibold))
                .foregroundStyle(WidgetPalette.maroon)
                .frame(width: family == .systemSmall ? 22 : 26)

            if let phraseURL = destination(for: phrase, shouldSpeak: false) {
                Link(destination: phraseURL) {
                    phraseText(phrase.text)
                }
                .buttonStyle(.plain)
            } else {
                phraseText(phrase.text)
            }

            if let speakURL = destination(for: phrase, shouldSpeak: true) {
                Link(destination: speakURL) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: family == .systemSmall ? 13 : 15, weight: .medium))
                        .foregroundStyle(WidgetPalette.maroon)
                        .frame(width: 34, height: 34)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("استمع إلى \(phrase.text)")
            }
        }
        .padding(.leading, family == .systemSmall ? 6 : 9)
        .padding(.trailing, family == .systemSmall ? 2 : 5)
        .padding(.vertical, family == .systemSmall ? 3 : 5)
        .background(
            isHighlighted ? WidgetPalette.highlight : WidgetPalette.card,
            in: RoundedRectangle(cornerRadius: 14)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(WidgetPalette.border, lineWidth: 0.8)
        }
    }

    private func phraseText(_ phrase: String) -> some View {
        Text(phrase)
            .font(family == .systemSmall ? .caption : .subheadline)
            .foregroundStyle(.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.68)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("ما فيه عبارات محفوظة")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Text("احفظ عبارة لتظهر هنا")
                .font(.caption)
                .foregroundStyle(WidgetPalette.green)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    private func destination(for phrase: WidgetPhrase, shouldSpeak: Bool) -> URL? {
        var components = URLComponents()
        components.scheme = "wassel"
        components.host = "phrase"
        components.path = "/\(phrase.id.uuidString)"
        if shouldSpeak {
            components.queryItems = [URLQueryItem(name: "speak", value: "1")]
        }
        return components.url
    }
}

struct WasselSavedPhrases: Widget {
    let kind = "WasselSavedPhrases"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SavedPhrasesProvider()) { entry in
            SavedPhrasesEntryView(entry: entry)
                .containerBackground(WidgetPalette.cream, for: .widget)
        }
        .configurationDisplayName("المحفوظات")
        .description("وصول سريع إلى العبارات المحفوظة")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

#Preview(as: .systemMedium) {
    WasselSavedPhrases()
} timeline: {
    SavedPhrasesEntry(date: .now, phrases: [
        WidgetPhrase(id: UUID(), text: "هل تمر الحافلة من هنا؟", categoryIcon: "bus.fill"),
        WidgetPhrase(id: UUID(), text: "أريد قهوة بدون سكر", categoryIcon: "cup.and.saucer.fill"),
        WidgetPhrase(id: UUID(), text: "أريد قائمة الطعام", categoryIcon: "fork.knife")
    ])
}
