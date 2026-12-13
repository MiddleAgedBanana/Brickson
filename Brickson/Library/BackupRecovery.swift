import Foundation

/// A valid version 1 backup that is larger than the one-step restore budget.
///
/// Keep the original bytes and a compact byte-range index. Each activation
/// plans only the selected part, preserving every source byte (docs/DECISIONS.md, "Backup file
/// format").
nonisolated struct BackupRecovery: Equatable, Sendable {
    /// The minimum allowance for a phrase in a v1 file, excluding its words.
    static let phraseOverhead = 102
    static let maximumPhrasesPerPart = 64
    static let maximumTextBytesPerPart = 2 * 1024 * 1024

    /// Exact source bytes. Recovery never rewrites or truncates this data.
    let originalData: Data
    /// What begins every identity this file's recovery gives, so a later
    /// Add knows the phrases this file added from the library's own.
    let mark: RecoveryMark
    fileprivate let categories: [CategoryReference]
    /// The first global part number for each category. Built once while the
    /// file is inspected off-main, so recovery navigation never scans an
    /// attacker-sized category index on the main actor.
    fileprivate let partStarts: [Int]
    let phraseCount: Int
    let partCount: Int

    var categoryCount: Int { categories.count }

    /// The numbers and bounded snapshot for one selectable recovery part.
    struct Part: Equatable, Sendable {
        let number: Int
        let count: Int
        let categoryNumber: Int
        let categoryCount: Int
        /// One-based phrase positions in the source category. Both are zero
        /// for an empty category.
        let firstPhraseNumber: Int
        let lastPhraseNumber: Int
        let phraseCountInCategory: Int
        let snapshot: LibrarySnapshot
    }

    /// Number-only information the recovery screen can draw without decoding
    /// or displaying any attacker-controlled text.
    struct PartPosition: Equatable, Sendable {
        let number: Int
        let count: Int
        let categoryNumber: Int
        let categoryCount: Int
        let firstPhraseNumber: Int
        let lastPhraseNumber: Int
        let phraseCountInCategory: Int
    }

    func position(of requested: Int) -> PartPosition? {
        guard let location = location(of: requested) else { return nil }
        let category = categories[location.category]
        let range = category.parts[location.part]
        return PartPosition(
            number: requested + 1,
            count: partCount,
            categoryNumber: location.category + 1,
            categoryCount: categoryCount,
            firstPhraseNumber: category.phrases.isEmpty ? 0 : range.lowerBound + 1,
            lastPhraseNumber: category.phrases.isEmpty ? 0 : range.upperBound,
            phraseCountInCategory: category.phrases.count
        )
    }

    /// Decodes one bounded part. The index was validated when the file was
    /// opened, so a failure means the retained bytes and index disagree and
    /// the part is refused rather than guessed at.
    func part(at requested: Int, matching identities: RecoveryIdentities = .init()) throws(BackupDecodeError) -> Part {
        guard let position = position(of: requested),
              let location = location(of: requested)
        else { throw .damaged }
        let category = categories[location.category]
        let range = category.parts[location.part]
        guard !category.hasOverlongName else { throw .categoryNameTooLong }
        guard !category.phrases[range].contains(where: \.isOverlong) else {
            throw .phraseTooLong
        }
        let name: String = try category.name.decode(from: originalData)
        let symbolName: String = try category.symbolName.decode(from: originalData)
        let isEmergency: Bool = try category.isEmergency.decode(from: originalData)
        let sourceCategoryID: UUID = try category.uuid.decode(from: originalData)
        // Match items already present before recovery, even after a move.
        // New items still need stable per-position IDs for repeated source IDs.
        let matchesCategory = identities.names[sourceCategoryID]?.utf8.elementsEqual(name.utf8) == true
        let categoryID = matchesCategory ? sourceCategoryID : mark.identity(
            source: sourceCategoryID,
            category: location.category,
            phrase: nil,
            text: name
        )
        let phrases = try category.phrases[range].enumerated().map { (offset, reference) throws(BackupDecodeError) -> LibrarySnapshot.Phrase in
            let text: String = try reference.text.decode(from: originalData)
            let sourceID: UUID = try reference.uuid.decode(from: originalData)
            return LibrarySnapshot.Phrase(
                id: identities.words[sourceID]?.utf8.elementsEqual(text.utf8) == true ? sourceID : mark.identity(
                    source: sourceID,
                    category: location.category,
                    phrase: range.lowerBound + offset,
                    text: text
                ),
                text: text
            )
        }
        return Part(
            number: position.number,
            count: position.count,
            categoryNumber: position.categoryNumber,
            categoryCount: position.categoryCount,
            firstPhraseNumber: position.firstPhraseNumber,
            lastPhraseNumber: position.lastPhraseNumber,
            phraseCountInCategory: position.phraseCountInCategory,
            snapshot: LibrarySnapshot(categories: [
                .init(
                    id: categoryID,
                    name: name,
                    symbolName: symbolName,
                    isEmergency: isEmergency,
                    phrases: phrases
                ),
            ])
        )
    }

    /// Finds the category and its local part with a binary search over the
    /// prefix index made during inspection.
    private func location(of requested: Int) -> (category: Int, part: Int)? {
        guard requested >= 0, requested < partCount, !partStarts.isEmpty else { return nil }
        var lower = 0
        var upper = partStarts.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            if partStarts[middle] <= requested {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        let category = lower - 1
        return (category, requested - partStarts[category])
    }
}

/// What begins every identity recovery gives one file's categories and
/// phrases: eight bytes made from every byte of the file. The rest of an
/// identity comes from the item's source identity, its place in the file and
/// its words, so the same part gives the same identities in every session,
/// and choosing it again adds nothing. The mark is how a later Add, before
/// or after the file is opened again, tells the phrases this file's recovery
/// added from the library's own words (`LibraryImport.recover`): a repeat
/// split across parts is kept, as one whole-file Add keeps it, and words the
/// library had before stay skipped (docs/DECISIONS.md, "Backup file format").
nonisolated struct RecoveryMark: Equatable, Hashable, Sendable {
    /// The first eight bytes of the identity, with its version (4) set.
    private let prefix: [UInt8]

    /// Reads the file eight bytes at a time: it can be 8 MiB, and every
    /// file opened for restore is read once to make its mark.
    init(fileBytes: some ContiguousBytes) {
        var hash = Self.Hash()
        fileBytes.withUnsafeBytes { raw in
            var offset = 0
            while offset + 8 <= raw.count {
                hash.add(word: raw.loadUnaligned(fromByteOffset: offset, as: UInt64.self))
                offset += 8
            }
            hash.add(raw[offset...])
            hash.add(word: UInt64(raw.count))
        }
        var prefix = hash.bytes
        prefix[6] = (prefix[6] & 0x0f) | 0x40
        self.prefix = prefix
    }

    /// Whether `id` is one this file's recovery gives. A random identity
    /// carries the mark by chance about once in 2^60.
    func isOn(_ id: UUID) -> Bool {
        withUnsafeBytes(of: id.uuid) { $0.prefix(8).elementsEqual(prefix) }
    }

    /// The identity for an item of this file: stable for its source
    /// identity, its place and its words. The person's words are unchanged.
    func identity(source: UUID, category: Int, phrase: Int?, text: String) -> UUID {
        var hash = Self.Hash()
        hash.add(source.uuidString.utf8)
        hash.add("|\(category)|\(phrase.map { String($0) } ?? "category")|".utf8)
        hash.add(text.utf8)
        var bytes = prefix + hash.bytes
        bytes[8] = (bytes[8] & 0x3f) | 0x80
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    /// FNV-1a, 64 bits. Not for secrecy: only to tell files and items apart.
    nonisolated private struct Hash {
        private var value: UInt64 = 0xcbf29ce484222325

        mutating func add<Bytes: Sequence>(_ bytes: Bytes) where Bytes.Element == UInt8 {
            for byte in bytes {
                value = (value ^ UInt64(byte)) &* 0x100000001b3
            }
        }

        /// Each step is one-to-one, so files that differ in one word never
        /// share a hash; the shift carries the high bits down.
        mutating func add(word: UInt64) {
            value = (value ^ word) &* 0x100000001b3
            value ^= value >> 32
        }

        var bytes: [UInt8] { (0..<8).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) } }
    }
}

/// What opening a structurally valid backup produced. Only `.ordinary` may
/// reach the one-step Add and Replace planner.
nonisolated enum BackupContents: Equatable, Sendable {
    case ordinary(LibrarySnapshot)
    case recovery(BackupRecovery)
}

/// Built once off the main thread. Strings share storage with the snapshot.
nonisolated struct RecoveryIdentities: Equatable, Sendable {
    private(set) var names: [UUID: String] = [:]
    private(set) var words: [UUID: String] = [:]

    init(_ baseline: LibrarySnapshot? = nil) {
        for category in baseline?.categories ?? [] {
            names[category.id] = category.name
            for phrase in category.phrases { words[phrase.id] = phrase.text }
        }
    }
}

/// A recovery session: the file, and the identities of the library it was
/// opened into, so an item already there keeps its own identity. Which
/// words a part skips follows the file's mark, not the session, so opening
/// the file again changes nothing (`RecoveryMark`).
nonisolated struct RecoveryRestore: Equatable, Sendable {
    let id: UUID
    let backup: BackupRecovery
    let identities: RecoveryIdentities

    @concurrent
    static func prepare(id: UUID, backup: BackupRecovery, baseline: LibrarySnapshot) async -> Self {
        Self(id: id, backup: backup, identities: RecoveryIdentities(baseline))
    }
}

// MARK: - Bounded byte index

nonisolated extension BackupRecovery {
    struct Inspection: Sendable {
        let recovery: BackupRecovery
        let isWithinInteractiveBudget: Bool
    }

    static func inspect(_ data: Data) throws(BackupDecodeError) -> Inspection {
        do {
            var parser = Parser(data)
            return try parser.parse()
        } catch let failure as ParseFailure {
            switch failure {
            case .syntax: throw .unreadable
            case .notObject: throw .notABackup
            case .damaged: throw .damaged
            }
        } catch let error as BackupDecodeError {
            throw error
        } catch {
            throw .damaged
        }
    }

    fileprivate struct ValueReference: Equatable, Sendable {
        let range: Range<Int>

        func decode<Value: Decodable>(
            from data: Data,
            as type: Value.Type = Value.self
        ) throws(BackupDecodeError) -> Value {
            guard range.lowerBound >= data.startIndex, range.upperBound <= data.endIndex else {
                throw .damaged
            }
            do {
                return try JSONDecoder().decode(type, from: Data(data[range]))
            } catch {
                throw .damaged
            }
        }
    }

    fileprivate struct PhraseReference: Equatable, Sendable {
        let uuid: ValueReference
        let text: ValueReference
        let textByteCount: Int
        let isOverlong: Bool
    }

    fileprivate struct CategoryReference: Equatable, Sendable {
        let uuid: ValueReference
        let name: ValueReference
        let hasOverlongName: Bool
        let symbolName: ValueReference
        let isEmergency: ValueReference
        let phrases: [PhraseReference]
        let parts: [Range<Int>]
    }

    private enum ParseFailure: Error {
        case syntax
        case notObject
        case damaged
    }

    /// Minimum size of this library in the v1 writer's pretty JSON.
    /// Each category costs 169 bytes, discounted by two for the first
    /// phrase. The first category's missing separator is counted in 81.
    /// Escaping and optional whitespace are checked by the actual writer.
    private struct Budget {
        var minimumBytes = 81
        var phraseCount = 0
        var hasOverlongPhrase = false
        var hasOverlongCategoryName = false
        /// A category with more than `LibraryRules.mostPhrasesInACategory`
        /// phrases, which recovery adds part by part until it is full.
        var hasOverfullCategory = false

        var isWithinInteractiveBudget: Bool {
            !hasOverlongPhrase && !hasOverlongCategoryName && !hasOverfullCategory
                && minimumBytes <= BackupCodec.maximumByteCount
        }
    }

    /// A small JSON parser for the permanent v1 shape. It validates every
    /// value but retains only byte ranges. Unknown values are skipped with a
    /// depth limit, so extensions cannot create recursive parser exhaustion.
    private struct Parser {
        let bytes: [UInt8]
        var index = 0
        var budget = Budget()

        init(_ data: Data) {
            bytes = Array(data)
            // Keep all ranges relative to the original bytes, including the mark.
            if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { index = 3 }
        }

        mutating func parse() throws -> Inspection {
            skipWhitespace()
            guard index < bytes.count else { throw ParseFailure.syntax }
            guard bytes[index] == Byte.leftBrace else {
                try skipValue(depth: 0)
                skipWhitespace()
                guard index == bytes.count else { throw ParseFailure.syntax }
                throw ParseFailure.notObject
            }
            index += 1

            var format: String?
            var formatWasPresent = false
            var version: Int?
            var versionWasPresent = false
            var categoriesStart: Int?

            skipWhitespace()
            if consume(Byte.rightBrace) {
                throw ParseFailure.notObject
            }
            while true {
                let key = try decodedString(try stringReference())
                try require(Byte.colon)
                switch key {
                case "format":
                    guard !formatWasPresent else { throw ParseFailure.damaged }
                    formatWasPresent = true
                    if peek() == Byte.quote {
                        format = try decodedString(try stringReference())
                    } else {
                        try skipValue(depth: 0)
                    }
                case "formatVersion":
                    guard !versionWasPresent else { throw ParseFailure.damaged }
                    versionWasPresent = true
                    if let reference = try? numberReference() {
                        version = try? decoded(reference, as: Int.self)
                    } else {
                        try skipValue(depth: 0)
                    }
                case "categories":
                    guard categoriesStart == nil else { throw ParseFailure.damaged }
                    // A future version may use a different payload shape.
                    categoriesStart = index
                    try skipValue(depth: 0)
                default:
                    try skipValue(depth: 0)
                }
                skipWhitespace()
                if consume(Byte.rightBrace) { break }
                try require(Byte.comma)
            }
            skipWhitespace()
            guard index == bytes.count else { throw ParseFailure.syntax }
            guard formatWasPresent, format == BackupCodec.format else { throw ParseFailure.notObject }
            guard versionWasPresent, let version, version >= 1 else { throw ParseFailure.damaged }
            guard version <= BackupCodec.formatVersion else { throw BackupDecodeError.newerVersion }
            guard let categoriesStart else { throw ParseFailure.damaged }
            index = categoriesStart
            guard peek() == Byte.leftBracket else { throw ParseFailure.damaged }
            let categories = try categoryArray()

            var partStarts: [Int] = []
            partStarts.reserveCapacity(categories.count)
            var partCount = 0
            for category in categories {
                partStarts.append(partCount)
                let (newCount, overflow) = partCount.addingReportingOverflow(category.parts.count)
                guard !overflow else { throw ParseFailure.damaged }
                partCount = newCount
            }
            let recovery = BackupRecovery(
                // Own the validated bytes after the security-scoped read
                // ends; a mapped source file cannot later change under this
                // index or become unavailable between selected parts.
                originalData: Data(bytes),
                mark: RecoveryMark(fileBytes: bytes),
                categories: categories,
                partStarts: partStarts,
                phraseCount: budget.phraseCount,
                partCount: partCount
            )
            return Inspection(
                recovery: recovery,
                isWithinInteractiveBudget: budget.isWithinInteractiveBudget
            )
        }

        mutating func categoryArray() throws -> [CategoryReference] {
            try require(Byte.leftBracket)
            var categories: [CategoryReference] = []
            skipWhitespace()
            if consume(Byte.rightBracket) { return categories }
            while true {
                categories.append(try category())
                budget.minimumBytes += 167
                skipWhitespace()
                if consume(Byte.rightBracket) { return categories }
                try require(Byte.comma)
            }
        }

        mutating func category() throws -> CategoryReference {
            guard peek() == Byte.leftBrace else {
                try skipValue(depth: 0)
                throw ParseFailure.damaged
            }
            try require(Byte.leftBrace)
            var uuid: ValueReference?
            var name: ValueReference?
            var hasOverlongName = false
            var symbolName: ValueReference?
            var isEmergency: ValueReference?
            var phrases: [PhraseReference]?
            skipWhitespace()
            if consume(Byte.rightBrace) { throw ParseFailure.damaged }
            while true {
                let key = try decodedString(try stringReference())
                try require(Byte.colon)
                switch key {
                case "uuid":
                    guard uuid == nil else { throw ParseFailure.damaged }
                    let reference = try requiredStringReference()
                    let _: UUID = try decoded(reference)
                    uuid = reference
                case "name":
                    guard name == nil else { throw ParseFailure.damaged }
                    let reference = try requiredStringReference()
                    let decoded = try decodedString(reference)
                    budget.minimumBytes += decoded.utf8.count
                    hasOverlongName = !LibraryRules.categoryNameFits(decoded)
                    if hasOverlongName { budget.hasOverlongCategoryName = true }
                    name = reference
                case "symbolName":
                    guard symbolName == nil else { throw ParseFailure.damaged }
                    let reference = try requiredStringReference()
                    budget.minimumBytes += try decodedString(reference).utf8.count
                    symbolName = reference
                case "isEmergency":
                    guard isEmergency == nil else { throw ParseFailure.damaged }
                    let reference = try boolReference()
                    let _: Bool = try decoded(reference)
                    isEmergency = reference
                case "phrases":
                    guard phrases == nil else { throw ParseFailure.damaged }
                    guard peek() == Byte.leftBracket else {
                        try skipValue(depth: 0)
                        throw ParseFailure.damaged
                    }
                    phrases = try phraseArray()
                default:
                    try skipValue(depth: 0)
                }
                skipWhitespace()
                if consume(Byte.rightBrace) { break }
                try require(Byte.comma)
            }
            guard let uuid, let name, let symbolName, let isEmergency, let phrases else {
                throw ParseFailure.damaged
            }
            if phrases.count > LibraryRules.mostPhrasesInACategory { budget.hasOverfullCategory = true }
            return CategoryReference(
                uuid: uuid,
                name: name,
                hasOverlongName: hasOverlongName,
                symbolName: symbolName,
                isEmergency: isEmergency,
                phrases: phrases,
                parts: recoveryParts(for: phrases)
            )
        }

        mutating func phraseArray() throws -> [PhraseReference] {
            try require(Byte.leftBracket)
            var phrases: [PhraseReference] = []
            skipWhitespace()
            if consume(Byte.rightBracket) { return phrases }
            while true {
                phrases.append(try phrase())
                skipWhitespace()
                if consume(Byte.rightBracket) { return phrases }
                try require(Byte.comma)
            }
        }

        mutating func phrase() throws -> PhraseReference {
            guard peek() == Byte.leftBrace else {
                try skipValue(depth: 0)
                throw ParseFailure.damaged
            }
            try require(Byte.leftBrace)
            var uuid: ValueReference?
            var text: ValueReference?
            var phraseTextByteCount: Int?
            var isOverlong = false
            skipWhitespace()
            if consume(Byte.rightBrace) { throw ParseFailure.damaged }
            while true {
                let key = try decodedString(try stringReference())
                try require(Byte.colon)
                switch key {
                case "uuid":
                    guard uuid == nil else { throw ParseFailure.damaged }
                    let reference = try requiredStringReference()
                    let _: UUID = try decoded(reference)
                    uuid = reference
                case "text":
                    guard text == nil else { throw ParseFailure.damaged }
                    let reference = try requiredStringReference()
                    let words = try decodedString(reference)
                    let textByteCount = words.utf8.count
                    isOverlong = !MessageComposer.fits(words)
                    if isOverlong { budget.hasOverlongPhrase = true }
                    budget.minimumBytes += BackupRecovery.phraseOverhead + textByteCount
                    budget.phraseCount += 1
                    text = reference
                    phraseTextByteCount = textByteCount
                default:
                    try skipValue(depth: 0)
                }
                skipWhitespace()
                if consume(Byte.rightBrace) { break }
                try require(Byte.comma)
            }
            guard let uuid, let text, let phraseTextByteCount else { throw ParseFailure.damaged }
            return PhraseReference(uuid: uuid, text: text, textByteCount: phraseTextByteCount, isOverlong: isOverlong)
        }

        /// Isolate an overlong phrase so a refused part never strands its
        /// valid neighbours. No part splits a phrase.
        private func recoveryParts(for phrases: [PhraseReference]) -> [Range<Int>] {
            guard !phrases.isEmpty else { return [0..<0] }
            var parts: [Range<Int>] = []
            var start = 0
            var textBytes = 0
            for index in phrases.indices {
                let (sum, overflow) = textBytes.addingReportingOverflow(phrases[index].textByteCount)
                let wouldExceedText = overflow || sum > BackupRecovery.maximumTextBytesPerPart
                if index > start,
                   phrases[index].isOverlong || phrases[start].isOverlong
                    || index - start >= BackupRecovery.maximumPhrasesPerPart || wouldExceedText {
                    parts.append(start..<index)
                    start = index
                    textBytes = phrases[index].textByteCount
                } else {
                    textBytes = sum
                }
            }
            parts.append(start..<phrases.endIndex)
            return parts
        }

        mutating func requiredStringReference() throws -> ValueReference {
            guard peek() == Byte.quote else {
                try skipValue(depth: 0)
                throw ParseFailure.damaged
            }
            return try stringReference()
        }

        mutating func stringReference() throws -> ValueReference {
            skipWhitespace()
            let start = index
            guard consume(Byte.quote) else { throw ParseFailure.syntax }
            while index < bytes.count {
                let byte = bytes[index]
                index += 1
                if byte == Byte.quote {
                    let reference = ValueReference(range: start..<index)
                    let _: String = try decoded(reference)
                    return reference
                }
                guard byte >= 0x20 else { throw ParseFailure.syntax }
                if byte == Byte.backslash {
                    guard index < bytes.count else { throw ParseFailure.syntax }
                    let escaped = bytes[index]
                    index += 1
                    if escaped == Byte.u {
                        guard index + 4 <= bytes.count,
                              bytes[index..<(index + 4)].allSatisfy(Byte.isHex)
                        else { throw ParseFailure.syntax }
                        index += 4
                    } else if !Byte.simpleEscapes.contains(escaped) {
                        throw ParseFailure.syntax
                    }
                }
            }
            throw ParseFailure.syntax
        }

        mutating func boolReference() throws -> ValueReference {
            skipWhitespace()
            let start = index
            if consumeLiteral("true") || consumeLiteral("false") {
                return ValueReference(range: start..<index)
            }
            try skipValue(depth: 0)
            throw ParseFailure.damaged
        }

        mutating func numberReference() throws -> ValueReference {
            skipWhitespace()
            let start = index
            _ = consume(Byte.minus)
            guard index < bytes.count else { throw ParseFailure.syntax }
            if consume(Byte.zero) {
                if index < bytes.count, Byte.isDigit(bytes[index]) { throw ParseFailure.syntax }
            } else {
                guard index < bytes.count, Byte.isOneToNine(bytes[index]) else { throw ParseFailure.syntax }
                index += 1
                while index < bytes.count, Byte.isDigit(bytes[index]) { index += 1 }
            }
            if consume(Byte.period) {
                guard index < bytes.count, Byte.isDigit(bytes[index]) else { throw ParseFailure.syntax }
                while index < bytes.count, Byte.isDigit(bytes[index]) { index += 1 }
            }
            if consume(Byte.e) || consume(Byte.capitalE) {
                _ = consume(Byte.plus) || consume(Byte.minus)
                guard index < bytes.count, Byte.isDigit(bytes[index]) else { throw ParseFailure.syntax }
                while index < bytes.count, Byte.isDigit(bytes[index]) { index += 1 }
            }
            return ValueReference(range: start..<index)
        }

        mutating func skipValue(depth: Int) throws {
            guard depth <= 64 else { throw ParseFailure.damaged }
            skipWhitespace()
            guard let byte = current else { throw ParseFailure.syntax }
            switch byte {
            case Byte.quote:
                _ = try stringReference()
            case Byte.leftBrace:
                index += 1
                skipWhitespace()
                if consume(Byte.rightBrace) { return }
                while true {
                    _ = try stringReference()
                    try require(Byte.colon)
                    try skipValue(depth: depth + 1)
                    skipWhitespace()
                    if consume(Byte.rightBrace) { return }
                    try require(Byte.comma)
                }
            case Byte.leftBracket:
                index += 1
                skipWhitespace()
                if consume(Byte.rightBracket) { return }
                while true {
                    try skipValue(depth: depth + 1)
                    skipWhitespace()
                    if consume(Byte.rightBracket) { return }
                    try require(Byte.comma)
                }
            case Byte.t:
                guard consumeLiteral("true") else { throw ParseFailure.syntax }
            case Byte.f:
                guard consumeLiteral("false") else { throw ParseFailure.syntax }
            case Byte.n:
                guard consumeLiteral("null") else { throw ParseFailure.syntax }
            default:
                _ = try numberReference()
            }
        }

        func decoded<Value: Decodable>(
            _ reference: ValueReference,
            as type: Value.Type = Value.self
        ) throws -> Value {
            do {
                return try JSONDecoder().decode(type, from: Data(bytes[reference.range]))
            } catch {
                throw ParseFailure.damaged
            }
        }

        func decodedString(_ reference: ValueReference) throws -> String {
            try decoded(reference, as: String.self)
        }

        var current: UInt8? { index < bytes.count ? bytes[index] : nil }

        mutating func peek() -> UInt8? {
            skipWhitespace()
            return current
        }

        mutating func skipWhitespace() {
            while index < bytes.count, Byte.whitespace.contains(bytes[index]) { index += 1 }
        }

        mutating func require(_ byte: UInt8) throws {
            skipWhitespace()
            guard consume(byte) else { throw ParseFailure.syntax }
        }

        mutating func consume(_ byte: UInt8) -> Bool {
            guard index < bytes.count, bytes[index] == byte else { return false }
            index += 1
            return true
        }

        mutating func consumeLiteral(_ literal: String) -> Bool {
            let literalBytes = Array(literal.utf8)
            guard index + literalBytes.count <= bytes.count,
                  bytes[index..<(index + literalBytes.count)].elementsEqual(literalBytes)
            else { return false }
            index += literalBytes.count
            return true
        }
    }

    private enum Byte {
        static let quote = UInt8(ascii: "\"")
        static let backslash = UInt8(ascii: "\\")
        static let leftBrace = UInt8(ascii: "{")
        static let rightBrace = UInt8(ascii: "}")
        static let leftBracket = UInt8(ascii: "[")
        static let rightBracket = UInt8(ascii: "]")
        static let colon = UInt8(ascii: ":")
        static let comma = UInt8(ascii: ",")
        static let minus = UInt8(ascii: "-")
        static let plus = UInt8(ascii: "+")
        static let period = UInt8(ascii: ".")
        static let zero = UInt8(ascii: "0")
        static let e = UInt8(ascii: "e")
        static let capitalE = UInt8(ascii: "E")
        static let t = UInt8(ascii: "t")
        static let f = UInt8(ascii: "f")
        static let n = UInt8(ascii: "n")
        static let u = UInt8(ascii: "u")
        static let whitespace: Set<UInt8> = [0x20, 0x09, 0x0a, 0x0d]
        static let simpleEscapes: Set<UInt8> = [
            UInt8(ascii: "\""), UInt8(ascii: "\\"), UInt8(ascii: "/"),
            UInt8(ascii: "b"), UInt8(ascii: "f"), UInt8(ascii: "n"),
            UInt8(ascii: "r"), UInt8(ascii: "t"),
        ]

        static func isDigit(_ byte: UInt8) -> Bool {
            byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9")
        }

        static func isOneToNine(_ byte: UInt8) -> Bool {
            byte >= UInt8(ascii: "1") && byte <= UInt8(ascii: "9")
        }

        static func isHex(_ byte: UInt8) -> Bool {
            isDigit(byte)
                || (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "f"))
                || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "F"))
        }
    }
}
