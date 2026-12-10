import Foundation

/// The backup file: a phrase library as JSON (docs/DECISIONS.md, "Backup
/// file format").
///
/// ```json
/// {
///   "categories" : [
///     {
///       "isEmergency" : false,
///       "name" : "Basics",
///       "phrases" : [
///         { "text" : "Hello.", "uuid" : "…" }
///       ],
///       "symbolName" : "bubble.left.and.bubble.right.fill",
///       "uuid" : "…"
///     }
///   ],
///   "format" : "brickson.library",
///   "formatVersion" : 1
/// }
/// ```
///
/// - `format` and the meaning of each `formatVersion` are permanent once a
///   backup exists anywhere. `format` is an internal name, never shown, so
///   it stays the same if the app is renamed.
/// - Array order is the order. There are no sort-order numbers.
/// - Categories and phrases only: no settings, no draft message, no device
///   name, no date (the privacy policy says a backup holds "your categories
///   and phrases"). The date belongs in the file name.
/// - Encoding is deterministic: the same library always gives the same
///   bytes. Words are never trimmed, normalized or reordered, so a library
///   exported, imported and exported again gives identical bytes.
///
/// The bundled starter phrases are a file in this format, read by the
/// same decoder.
nonisolated enum BackupCodec {
    static let format = "brickson.library"
    static let formatVersion = 1
    /// The encoded-size backstop. Decoded structure and text have their own
    /// smaller limits below, because a compact file can hold many objects.
    static let maximumByteCount = 8 * 1024 * 1024
    /// The one-step restore budget. A valid version 1 file outside it is
    /// opened through `BackupRecovery`, not refused or decoded into one large
    /// snapshot. Version 1 export remains governed only by its original
    /// encoded-size contract below.
    static let maximumCategoryCount = 64
    static let maximumPhrasesPerCategory = 512
    static let maximumPhraseCount = 4_096
    static let maximumFieldByteCount = 64 * 1024
    static let maximumDecodedTextByteCount = 2 * 1024 * 1024

    static func encode(_ library: LibrarySnapshot) throws -> Data {
        let document = Document(
            format: format,
            formatVersion: formatVersion,
            categories: library.categories.map { category in
                Document.Category(
                    uuid: category.id,
                    name: category.name,
                    symbolName: category.symbolName,
                    isEmergency: category.isEmergency,
                    phrases: category.phrases.map { Document.Phrase(uuid: $0.id, text: $0.text) }
                )
            }
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(document)
        guard data.count <= maximumByteCount else { throw BackupEncodeError.tooLarge }
        return data
    }

    /// Reads a backup small enough for one-step restore. Callers that accept
    /// an untrusted file use `contents(_:)`, which returns a bounded recovery
    /// index instead of making a full snapshot when this budget is exceeded.
    static func decode(_ data: Data) throws(BackupDecodeError) -> LibrarySnapshot {
        switch try contents(data) {
        case .ordinary(let library): return library
        case .recovery: throw .recoveryRequired
        }
    }

    /// Validates and classifies a backup before restore planning. The byte
    /// index validates every v1 field while retaining only ranges. A full
    /// Codable document is made only after that index proves the one-step
    /// category, phrase and text budgets.
    static func contents(_ data: Data) throws(BackupDecodeError) -> BackupContents {
        guard data.count <= maximumByteCount else { throw .tooLarge }
        let inspection = try BackupRecovery.inspect(data)
        guard inspection.isWithinInteractiveBudget else {
            return .recovery(inspection.recovery)
        }
        let document: Document
        do {
            document = try JSONDecoder().decode(Document.self, from: inspection.recovery.originalData)
        } catch {
            throw .damaged
        }
        let library = LibrarySnapshot(categories: document.categories.map { category in
            LibrarySnapshot.Category(
                id: category.uuid,
                name: category.name,
                symbolName: category.symbolName,
                isEmergency: category.isEmergency,
                phrases: category.phrases.map { LibrarySnapshot.Phrase(id: $0.uuid, text: $0.text) }
            )
        })
        // The byte index and Codable representation must agree before a full
        // snapshot can reach restore planning.
        guard isWithinResourceBudget(library) else { throw .damaged }
        return .ordinary(library)
    }

    /// The shared one-step boundary for decoded backups. Existing libraries
    /// and version 1 export are not rejected by it.
    static func isWithinResourceBudget(_ library: LibrarySnapshot) -> Bool {
        isWithinResourceBudget(
            library.categories,
            name: { $0.name },
            symbolName: { $0.symbolName },
            phrases: { $0.phrases },
            phraseText: { $0.text }
        )
    }

    private static func isWithinResourceBudget<Categories: Collection, Phrases: Collection>(
        _ categories: Categories,
        name: (Categories.Element) -> String,
        symbolName: (Categories.Element) -> String,
        phrases: (Categories.Element) -> Phrases,
        phraseText: (Phrases.Element) -> String
    ) -> Bool {
        guard categories.count <= maximumCategoryCount else { return false }
        var phraseCount = 0
        var textByteCount = 0

        func adding(_ text: String, to total: inout Int) -> Bool {
            let bytes = text.utf8.count
            guard bytes <= maximumFieldByteCount else { return false }
            let (sum, overflow) = total.addingReportingOverflow(bytes)
            guard !overflow, sum <= maximumDecodedTextByteCount else { return false }
            total = sum
            return true
        }

        for category in categories {
            let categoryPhrases = phrases(category)
            guard categoryPhrases.count <= maximumPhrasesPerCategory,
                  adding(name(category), to: &textByteCount),
                  adding(symbolName(category), to: &textByteCount)
            else { return false }

            let (newPhraseCount, overflow) = phraseCount.addingReportingOverflow(categoryPhrases.count)
            guard !overflow, newPhraseCount <= maximumPhraseCount else { return false }
            phraseCount = newPhraseCount

            for phrase in categoryPhrases {
                guard adding(phraseText(phrase), to: &textByteCount) else { return false }
            }
        }
        return true
    }

    /// The file's shape. Field names are permanent: never rename them. This
    /// full Codable representation is used for export and only after the byte
    /// index proves an imported file fits the one-step restore budget.
    private struct Document: Codable {
        let format: String
        let formatVersion: Int
        let categories: [Category]

        struct Category: Codable {
            let uuid: UUID
            let name: String
            let symbolName: String
            let isEmergency: Bool
            let phrases: [Phrase]
        }

        struct Phrase: Codable {
            let uuid: UUID
            let text: String
        }
    }
}

/// Why a file could not be read as a backup. Nothing was changed.
nonisolated enum BackupDecodeError: Error, Equatable, Sendable {
    case tooLarge
    /// A valid v1 backup that must use the bounded recovery path instead of
    /// becoming one full snapshot. `contents(_:)` returns that path directly.
    case recoveryRequired
    /// Not JSON at all, or cut short.
    case unreadable
    /// JSON, but not a phrase backup.
    case notABackup
    /// A backup from a newer version of the app, which this one cannot
    /// read without guessing.
    case newerVersion
    /// A phrase backup with something missing or of the wrong kind.
    case damaged

    var message: String {
        switch self {
        case .tooLarge:
            String(localized: "This file is too large to be a phrase backup. Nothing was changed.")
        case .recoveryRequired:
            String(localized: "This backup needs to be recovered in smaller parts. Nothing was changed.")
        case .unreadable:
            String(localized: "This file couldn't be read. It may be damaged or not a phrase backup. Nothing was changed.")
        case .notABackup:
            String(localized: "This file isn't a phrase backup. Nothing was changed.")
        case .newerVersion:
            String(localized: "This backup was made by a newer version of the app. Update the app, then try again. Nothing was changed.")
        case .damaged:
            String(localized: "This backup is damaged and couldn't be read. Nothing was changed.")
        }
    }
}

/// Why a backup could not be written. Nothing was written.
nonisolated enum BackupEncodeError: Error, Equatable, Sendable {
    /// The library is larger than the original encoded backup budget.
    case tooLarge

    var message: String {
        switch self {
        case .tooLarge:
            String(localized: "This library is too large to fit in one backup. Nothing was saved.")
        }
    }
}
