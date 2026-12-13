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
    /// Both the input file and Brickson's own v1 encoding must fit.
    static let maximumByteCount = 8 * 1024 * 1024

    static func encode(_ library: LibrarySnapshot) throws -> Data {
        guard !library.hasOverlongCategoryName else { throw BackupEncodeError.categoryNameTooLong }
        guard !library.hasOverlongPhrase else { throw BackupEncodeError.phraseTooLong }
        guard !library.hasOverfullCategory else { throw BackupEncodeError.categoryTooFull }
        guard !library.hasOverlongSymbolName else { throw BackupEncodeError.symbolNameTooLong }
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

    /// Reads a backup that fits the v1 export rules. Callers that accept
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
    /// Codable document is made only after the text and size preflight.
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
        // Escaping and indentation can make compact JSON larger on export.
        // Use the writer's exact boundary, including equality.
        do {
            _ = try encode(library)
        } catch is BackupEncodeError {
            return .recovery(inspection.recovery)
        } catch {
            throw .damaged
        }
        return .ordinary(library)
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

nonisolated extension LibrarySnapshot {
    var hasOverlongCategoryName: Bool {
        categories.contains { !LibraryRules.categoryNameFits($0.name) }
    }

    var hasOverlongPhrase: Bool {
        categories.contains { category in
            category.phrases.contains { !MessageComposer.fits($0.text) }
        }
    }

    /// Whether a category has more than `LibraryRules.mostPhrasesInACategory`
    /// phrases (docs/DECISIONS.md, "Large libraries stay responsive").
    var hasOverfullCategory: Bool {
        categories.contains { $0.phrases.count > LibraryRules.mostPhrasesInACategory }
    }

    /// Whether a category's picture name is longer than a backup may hold
    /// (`LibraryRules.symbolNameFits`), which restore refuses.
    var hasOverlongSymbolName: Bool {
        categories.contains { !LibraryRules.symbolNameFits($0.symbolName) }
    }
}

/// Why a file could not be read as a backup. Nothing was changed.
nonisolated enum BackupDecodeError: Error, Equatable, Sendable {
    case tooLarge
    /// A valid v1 backup that must use the bounded recovery path instead of
    /// becoming one full snapshot. `contents(_:)` returns that path directly.
    case recoveryRequired
    case categoryNameTooLong
    case phraseTooLong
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
        case .categoryNameTooLong:
            String(localized: "A category in this backup has a name too long for Home's category buttons. The backup file was not changed.")
        case .phraseTooLong:
            String(localized: "A phrase in this part is too long. This part wasn’t added. The backup file is unchanged.")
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
    case categoryNameTooLong
    case phraseTooLong
    /// A category has more than `LibraryRules.mostPhrasesInACategory`
    /// phrases, which only a library saved before that limit can.
    case categoryTooFull
    /// A category's picture name is longer than restore accepts, which
    /// only a library saved before restore checked it can hold.
    case symbolNameTooLong

    var message: String {
        switch self {
        case .categoryNameTooLong:
            String(localized: "A category name is too long for a backup. Shorten it in the Library before exporting.")
        case .categoryTooFull:
            String(localized: "A category has more than \(LibraryRules.mostPhrasesInACategory) phrases, too many for a backup. Move or delete some of them in the Library before exporting.")
        case .phraseTooLong:
            String(localized: "A phrase is too long for a backup. Shorten it in the Library before exporting.")
        case .symbolNameTooLong:
            String(localized: "A category's picture name is too long for a backup. Choose its picture again in the Library before exporting.")
        case .tooLarge:
            String(localized: "This library is too large to fit in one backup. Nothing was saved.")
        }
    }
}
