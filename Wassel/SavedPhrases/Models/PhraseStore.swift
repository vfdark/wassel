import Foundation
import Observation
import OSLog
import SwiftData

// Single source of truth shared by the camera, conversation, and saved phrases.
@MainActor @Observable
final class PhraseStore {
    private static let legacyKey = "savedPhrases"
    private static let migrationID = "user-defaults-phrases-v1"
    private static let logger = Logger(subsystem: "com.wassel.app", category: "SavedPhrases")

    @ObservationIgnored private var container: ModelContainer?
    private let sharesWidgetSnapshot: Bool
    private(set) var phrases: [Phrase] = []
    private(set) var isReadOnly = false

    init(defaults: UserDefaults = .standard, storeURL: URL? = nil, inMemory: Bool = false) {
        sharesWidgetSnapshot = !inMemory
        let schema = Schema([StoredPhrase.self, PhraseMigration.self])
        let configuration: ModelConfiguration
        if let storeURL {
            configuration = ModelConfiguration(
                "SavedPhrases", schema: schema, url: storeURL, cloudKitDatabase: .none
            )
        } else {
            configuration = ModelConfiguration(
                "SavedPhrases", schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none
            )
        }

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let context = container.mainContext
            context.autosaveEnabled = false
            if !inMemory {
                try migrateLegacyPhrases(from: defaults, into: context)
            }
            phrases = try fetchRecords(in: context).map(\.phrase)
            self.container = container
            if sharesWidgetSnapshot {
                SavedPhrasesWidgetSnapshot.publish(phrases)
            }
        } catch {
            Self.logger.error("Could not open saved phrases: \(error.localizedDescription, privacy: .private)")
            isReadOnly = true
            // Keep readable legacy data available if the new store cannot be opened.
            if !inMemory, let data = defaults.data(forKey: Self.legacyKey),
               let legacy = try? JSONDecoder().decode([Phrase].self, from: data) {
                phrases = legacy
            }
        }
    }

    func contains(_ text: String) -> Bool {
        let key = Self.normalized(text)
        return phrases.contains { Self.normalized($0.text) == key }
    }

    @discardableResult
    func remove(_ text: String) throws -> Bool {
        let key = Self.normalized(text)
        guard contains(text) else { return false }
        try updateRecords { context, records in
            let removed = records.filter { $0.normalizedText == key }
            removed.forEach { context.delete($0) }
            return records.filter { $0.normalizedText != key }
        }
        return true
    }

    func add(_ text: String, to category: PhraseCategory) throws {
        let text = Self.normalized(text)
        guard !text.isEmpty else { return }
        try updateRecords { context, records in
            if let record = records.first(where: { $0.normalizedText == text }) {
                record.category = category
                return records
            }
            let phrase = Phrase(text: text, category: category)
            let record = StoredPhrase(phrase: phrase, normalizedText: text,
                                      position: (records.first?.position ?? -1) + 1)
            context.insert(record)
            return [record] + records
        }
    }

    func delete(_ phrase: Phrase) throws {
        try updateRecords { context, records in
            if let record = records.first(where: { $0.phraseID == phrase.id }) {
                context.delete(record)
            }
            return records.filter { $0.phraseID != phrase.id }
        }
    }

    private func migrateLegacyPhrases(from defaults: UserDefaults, into context: ModelContext) throws {
        let markers = try context.fetch(FetchDescriptor<PhraseMigration>())
        guard !markers.contains(where: { $0.identifier == Self.migrationID }) else { return }

        let existing = try fetchRecords(in: context)
        var ids = Set(existing.map(\.phraseID))
        var keys = Set(existing.map(\.normalizedText))
        var position = (existing.last?.position ?? 1) - 1
        if let data = defaults.data(forKey: Self.legacyKey) {
            let legacy = try JSONDecoder().decode([Phrase].self, from: data)
            for phrase in legacy {
                let key = Self.normalized(phrase.text)
                guard !ids.contains(phrase.id), !keys.contains(key) else { continue }
                context.insert(StoredPhrase(phrase: phrase, normalizedText: key, position: position))
                ids.insert(phrase.id)
                keys.insert(key)
                position -= 1
            }
        }

        // Persist the import and its marker together. Keep the old JSON as a backup.
        context.insert(PhraseMigration(identifier: Self.migrationID))
        try context.save()
    }

    private func fetchRecords(in context: ModelContext) throws -> [StoredPhrase] {
        try context.fetch(FetchDescriptor(sortBy: [SortDescriptor(\StoredPhrase.position, order: .reverse)]))
    }

    private func updateRecords(
        _ update: (ModelContext, [StoredPhrase]) -> [StoredPhrase]
    ) throws {
        guard let context = container?.mainContext else { throw StoreError.unavailable }
        let records = try fetchRecords(in: context)
        let updated = update(context, records)
        do {
            if context.hasChanges { try context.save() }
            phrases = updated.map(\.phrase)
            if sharesWidgetSnapshot {
                SavedPhrasesWidgetSnapshot.publish(phrases)
            }
        } catch {
            context.rollback()
            Self.logger.error("Could not update saved phrases: \(error.localizedDescription, privacy: .private)")
            throw error
        }
    }

    private static func normalized(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private enum StoreError: Error { case unavailable }
}

@Model
private final class StoredPhrase {
    @Attribute(.unique) var phraseID: UUID
    @Attribute(.unique) var normalizedText: String
    var text: String
    var category: PhraseCategory
    var position: Int

    init(phrase: Phrase, normalizedText: String, position: Int) {
        phraseID = phrase.id
        text = phrase.text
        category = phrase.category
        self.normalizedText = normalizedText
        self.position = position
    }

    var phrase: Phrase { Phrase(id: phraseID, text: text, category: category) }
}

@Model
private final class PhraseMigration {
    @Attribute(.unique) var identifier: String

    init(identifier: String) { self.identifier = identifier }
}
