import Foundation
import Testing
@testable import Brickson

/// The backup file format. Words must come back byte for byte, and a file
/// that is not a readable backup is refused with a reason, never guessed at.
struct BackupCodecTests {
    private typealias F = LibraryFixtures

    /// Text that a careless codec or store would change. Each entry names
    /// what it guards.
    static let hardWords: [String] = [
        "Caf\u{E9}",                    // é as one scalar (NFC)
        "Cafe\u{301}",                  // e plus a combining accent (NFD)
        "👋🏽 👨‍👩‍👧",                         // skin tone and a joined family
        "שלום, מה שלומך?",              // right to left
        "line one\nline two\ttab",
        "before\u{2028}after",           // line separator
        "It’s “quoted” and it's \"quoted\"",
        "  leading and trailing spaces  ",
        "slash / backslash \\ and <html>",
        String(repeating: "A long phrase that keeps going. ", count: 300),
    ]

    static var hardLibrary: LibrarySnapshot {
        LibrarySnapshot(categories: [
            .init(id: F.id(100), name: "Caf\u{E9}", symbolName: "cup.and.saucer.fill", isEmergency: false, phrases:
                hardWords.enumerated().map { .init(id: F.id(101 + $0.offset), text: $0.element) }),
            // A name the editor's symbol list does not have, kept as written.
            .init(id: F.id(300), name: "Cafe\u{301} menu", symbolName: "no.such.symbol", isEmergency: false, phrases: []),
            F.emergency,
        ])
    }

    private func bytes(_ library: LibrarySnapshot) -> [[UInt8]] {
        library.categories.flatMap { category in
            [Array(category.name.utf8), Array(category.symbolName.utf8)] + category.phrases.map { Array($0.text.utf8) }
        }
    }

    // MARK: Round trips

    /// Fails if encoding depends on anything but the library (unsorted
    /// keys, a timestamp).
    @Test func theSameLibraryAlwaysGivesTheSameBytes() throws {
        #expect(try BackupCodec.encode(Self.hardLibrary) == BackupCodec.encode(Self.hardLibrary))
    }

    /// Fails if the codec trims, normalizes or reorders anything.
    @Test func wordsSurviveByteForByte() throws {
        let encoded = try BackupCodec.encode(Self.hardLibrary)
        let decoded = try BackupCodec.decode(encoded)

        #expect(decoded == Self.hardLibrary)
        #expect(bytes(decoded) == bytes(Self.hardLibrary))
        #expect(try BackupCodec.encode(decoded) == encoded)
    }

    /// Swift's `==` calls these equal; the person's file must not.
    @Test func composedAndDecomposedAccentsStayDistinct() throws {
        let decoded = try BackupCodec.decode(BackupCodec.encode(Self.hardLibrary))
        let phrases = decoded.categories[0].phrases
        #expect(Array(phrases[0].text.utf8) == [0x43, 0x61, 0x66, 0xC3, 0xA9])
        #expect(Array(phrases[1].text.utf8) == [0x43, 0x61, 0x66, 0x65, 0xCC, 0x81])
        #expect(phrases[0].text == phrases[1].text, "Swift's == treats them as equal")
        #expect(LibrarySnapshot.Phrase(id: F.id(101), text: phrases[1].text) != phrases[0])
    }

    @Test func anEmptyLibraryRoundTrips() throws {
        #expect(try BackupCodec.decode(BackupCodec.encode(.empty)) == .empty)
    }

    // MARK: The format

    /// The field names and the header are permanent. Fails if one is
    /// renamed or a field is added, which old backups and old versions of
    /// the app would not understand.
    @Test func theFileHasExactlyTheDocumentedFields() throws {
        let data = try BackupCodec.encode(F.library)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["format", "formatVersion", "categories"])
        #expect(object["format"] as? String == "brickson.library")
        #expect(object["formatVersion"] as? Int == 1)
        let categories = try #require(object["categories"] as? [[String: Any]])
        #expect(Set(categories[0].keys) == ["uuid", "name", "symbolName", "isEmergency", "phrases"])
        let phrases = try #require(categories[0]["phrases"] as? [[String: Any]])
        #expect(Set(phrases[0].keys) == ["uuid", "text"])
        #expect(phrases.map { $0["text"] as? String } == ["Hello.", "Thank you.", "Goodbye."])
    }

    /// A file written by hand, with its own spacing and key order, reads
    /// the same.
    @Test func aHandWrittenFileReads() throws {
        let json = """
        {"formatVersion": 1, "format": "brickson.library", "categories": [
          {"name": "Emergency", "uuid": "00000000-0000-4000-8000-000000000200",
           "isEmergency": true, "symbolName": "exclamationmark.triangle.fill",
           "phrases": [{"text": "I need help now.", "uuid": "00000000-0000-4000-8000-000000000201"},
                       {"uuid": "00000000-0000-4000-8000-000000000202", "text": "Please come here."}]}
        ]}
        """
        let library = try BackupCodec.decode(Data(json.utf8))
        #expect(library == LibrarySnapshot(categories: [F.emergency]))
    }

    // MARK: Files that are refused

    private func refusal(_ json: String) -> BackupDecodeError? {
        refusal(Data(json.utf8))
    }

    private func refusal(_ data: Data) -> BackupDecodeError? {
        do throws(BackupDecodeError) {
            _ = try BackupCodec.decode(data)
            return nil
        } catch {
            return error
        }
    }

    /// Writes the documented JSON shape without using `BackupCodec.encode`,
    /// so tests can present a structurally valid file outside its budget.
    private func uncheckedData(_ library: LibrarySnapshot) throws -> Data {
        let categories: [[String: Any]] = library.categories.map { category in
            [
                "uuid": category.id.uuidString,
                "name": category.name,
                "symbolName": category.symbolName,
                "isEmergency": category.isEmergency,
                "phrases": category.phrases.map { phrase in
                    ["uuid": phrase.id.uuidString, "text": phrase.text]
                },
            ]
        }
        return try JSONSerialization.data(withJSONObject: [
            "format": BackupCodec.format,
            "formatVersion": BackupCodec.formatVersion,
            "categories": categories,
        ])
    }

    private func category(
        _ number: Int,
        name: String? = nil,
        symbolName: String = "star.fill",
        phraseTexts: [String] = []
    ) -> LibrarySnapshot.Category {
        LibrarySnapshot.Category(
            id: F.id(10_000 + number),
            name: name ?? "Category \(number)",
            symbolName: symbolName,
            isEmergency: false,
            phrases: phraseTexts.enumerated().map { index, text in
                LibrarySnapshot.Phrase(id: F.id(1_000_000 + number * 1_000 + index), text: text)
            }
        )
    }

    private func recovery(_ data: Data) throws -> BackupRecovery? {
        guard case .recovery(let recovery) = try BackupCodec.contents(data) else { return nil }
        return recovery
    }

    private func expectRecovery(_ library: LibrarySnapshot) throws {
        let data = try uncheckedData(library)
        #expect(data.count < BackupCodec.maximumByteCount, "The one-step limit, not the encoded-size limit, must select recovery")
        let indexed = try #require(try recovery(data))
        #expect(indexed.originalData == data)
    }

    private static let validCategory = """
    {"uuid": "00000000-0000-4000-8000-000000000100", "name": "Basics", "symbolName": "star.fill", "isEmergency": false, "phrases": []}
    """

    @Test func aFileTooLargeIsRefusedBeforeReading() {
        let data = Data(repeating: UInt8(ascii: " "), count: BackupCodec.maximumByteCount + 1)
        #expect(refusal(data) == .tooLarge)
    }

    /// Fails if compact JSON can send oversized category or phrase arrays to
    /// one-step restore planning instead of the bounded recovery index.
    @Test func decodedCardinalityHasABudget() throws {
        let tooManyCategories = LibrarySnapshot(categories:
            (0...BackupCodec.maximumCategoryCount).map { category($0) }
        )
        try expectRecovery(tooManyCategories)
        let categoryRecovery = try #require(try recovery(uncheckedData(tooManyCategories)))
        #expect(categoryRecovery.partCount == BackupCodec.maximumCategoryCount + 1)
        #expect(categoryRecovery.position(of: BackupCodec.maximumCategoryCount)?.categoryNumber == BackupCodec.maximumCategoryCount + 1)

        let tooManyInOneCategory = LibrarySnapshot(categories: [
            category(0, phraseTexts: Array(repeating: "Phrase.", count: BackupCodec.maximumPhrasesPerCategory + 1)),
        ])
        try expectRecovery(tooManyInOneCategory)

        var remaining = BackupCodec.maximumPhraseCount + 1
        var categories: [LibrarySnapshot.Category] = []
        while remaining > 0 {
            let count = min(remaining, BackupCodec.maximumPhrasesPerCategory)
            categories.append(category(categories.count, phraseTexts: Array(repeating: "Phrase.", count: count)))
            remaining -= count
        }
        try expectRecovery(LibrarySnapshot(categories: categories))
    }

    /// Fails if one decoded field or aggregate text can enter one-step
    /// planning instead of remaining available through bounded recovery.
    @Test func decodedTextHasPerFieldAndAggregateBudgets() throws {
        let oversized = String(repeating: "x", count: BackupCodec.maximumFieldByteCount + 1)
        try expectRecovery(LibrarySnapshot(categories: [category(0, name: oversized)]))
        try expectRecovery(LibrarySnapshot(categories: [category(0, symbolName: oversized)]))
        try expectRecovery(LibrarySnapshot(categories: [category(0, phraseTexts: [oversized])]))

        let escaped = String(repeating: "\\u0061", count: BackupCodec.maximumFieldByteCount + 1)
        let escapedJSON = """
        {"format": "brickson.library", "formatVersion": 1, "categories": [
          {"uuid": "00000000-0000-4000-8000-000000000100", "name": "C", "symbolName": "star.fill", "isEmergency": false,
           "phrases": [{"uuid": "00000000-0000-4000-8000-000000000101", "text": "\(escaped)"}]}
        ]}
        """
        #expect(Data(escapedJSON.utf8).count < BackupCodec.maximumByteCount)
        #expect(try recovery(Data(escapedJSON.utf8)) != nil)

        let fullField = String(repeating: "x", count: BackupCodec.maximumFieldByteCount)
        let aggregate = LibrarySnapshot(categories: [
            category(
                0,
                name: "C",
                symbolName: "s",
                phraseTexts: Array(repeating: fullField, count: BackupCodec.maximumDecodedTextByteCount / fullField.utf8.count + 1)
            ),
        ])
        try expectRecovery(aggregate)
        let aggregateRecovery = try #require(try recovery(uncheckedData(aggregate)))
        #expect(aggregateRecovery.partCount == 2)
        #expect(try aggregateRecovery.part(at: 0).snapshot.categories[0].phrases.count == 32)
        #expect(try aggregateRecovery.part(at: 1).snapshot.categories[0].phrases.count == 1)

        let individuallyLong = String(
            repeating: "x",
            count: BackupRecovery.maximumTextBytesPerPart + 1
        )
        let individual = LibrarySnapshot(categories: [category(1, phraseTexts: [individuallyLong])])
        let individualRecovery = try #require(try recovery(uncheckedData(individual)))
        #expect(individualRecovery.partCount == 1)
        #expect(try individualRecovery.part(at: 0).snapshot.categories[0].phrases[0].text == individuallyLong)
    }

    /// Exact limits remain valid, so the checks do not reject their boundary
    /// or change any accepted words.
    @Test func exactResourceBudgetBoundariesRoundTrip() throws {
        let categoryBoundary = LibrarySnapshot(categories:
            (0..<BackupCodec.maximumCategoryCount).map { category($0) }
        )
        let perCategoryBoundary = LibrarySnapshot(categories: [
            category(0, phraseTexts: Array(repeating: "Phrase.", count: BackupCodec.maximumPhrasesPerCategory)),
        ])
        let phraseBoundary = LibrarySnapshot(categories:
            (0..<(BackupCodec.maximumPhraseCount / BackupCodec.maximumPhrasesPerCategory)).map {
                category($0, phraseTexts: Array(repeating: "Phrase.", count: BackupCodec.maximumPhrasesPerCategory))
            }
        )
        let fieldBoundary = LibrarySnapshot(categories: [
            category(0, phraseTexts: [String(repeating: "x", count: BackupCodec.maximumFieldByteCount)]),
        ])

        let metadataBytes = "C".utf8.count + "s".utf8.count
        let phraseBytes = BackupCodec.maximumDecodedTextByteCount - metadataBytes
        let fullFields = phraseBytes / BackupCodec.maximumFieldByteCount
        let remainder = phraseBytes % BackupCodec.maximumFieldByteCount
        let aggregateTexts = Array(repeating: String(repeating: "x", count: BackupCodec.maximumFieldByteCount), count: fullFields)
            + (remainder == 0 ? [] : [String(repeating: "x", count: remainder)])
        let aggregateBoundary = LibrarySnapshot(categories: [
            category(0, name: "C", symbolName: "s", phraseTexts: aggregateTexts),
        ])

        for boundary in [categoryBoundary, perCategoryBoundary, phraseBoundary, fieldBoundary, aggregateBoundary] {
            let encoded = try BackupCodec.encode(boundary)
            #expect(try BackupCodec.decode(encoded) == boundary)
        }
    }

    /// Version 1 predates structural limits. Files above the first
    /// remediation thresholds but inside today's one-step budget still use
    /// ordinary byte-lossless restore.
    @Test func largerVersionOneBackupsStillRestoreNormally() throws {
        let moreCategories = LibrarySnapshot(categories: (0...32).map { category($0) })
        let moreInOneCategory = LibrarySnapshot(categories: [
            category(0, phraseTexts: Array(repeating: "Phrase.", count: 129)),
        ])
        let morePhrases = LibrarySnapshot(categories: [
            category(0, phraseTexts: Array(repeating: "First.", count: 257)),
            category(1, phraseTexts: Array(repeating: "Second.", count: 256)),
        ])
        let longerField = LibrarySnapshot(categories: [
            category(0, phraseTexts: [String(repeating: "x", count: 16 * 1024 + 1)]),
        ])
        let moreText = LibrarySnapshot(categories: [
            category(0, phraseTexts: Array(repeating: String(repeating: "x", count: 64 * 1024), count: 9)),
        ])

        for legacy in [moreCategories, moreInOneCategory, morePhrases, longerField, moreText] {
            let encoded = try BackupCodec.encode(legacy)
            #expect(try BackupCodec.decode(encoded) == legacy)
            #expect(try BackupCodec.encode(BackupCodec.decode(encoded)) == encoded)
        }
    }

    /// Fails if revision 2's 512-phrase or 64-KiB-field caps lock an existing
    /// v1 library out of export or recovery, truncate a phrase, or decode the
    /// whole oversized snapshot before selection.
    @Test func filesAboveOneStepLimitsRemainExportableAndRecoverable() throws {
        let manyPhrases = LibrarySnapshot(categories: [
            category(0, phraseTexts: (0...BackupCodec.maximumPhrasesPerCategory).map { "Phrase \($0)." }),
        ])
        let longText = String(repeating: "x", count: BackupCodec.maximumFieldByteCount + 1_024)
        let longPhrase = LibrarySnapshot(categories: [category(1, phraseTexts: [longText])])

        let manyBytes = try BackupCodec.encode(manyPhrases)
        let manyRecovery = try #require(try recovery(manyBytes))
        #expect(manyRecovery.originalData == manyBytes)
        #expect(manyRecovery.partCount == 9)
        #expect(try manyRecovery.part(at: 0).snapshot.categories[0].phrases.count == BackupRecovery.maximumPhrasesPerPart)
        #expect(try manyRecovery.part(at: 8).snapshot.categories[0].phrases.count == 1)

        let longBytes = try BackupCodec.encode(longPhrase)
        let longRecovery = try #require(try recovery(longBytes))
        let recoveredText = try #require(longRecovery.part(at: 0).snapshot.categories.first?.phrases.first?.text)
        #expect(Array(recoveredText.utf8) == Array(longText.utf8))
        #expect(longRecovery.originalData == longBytes)
        #expect(refusal(longBytes) == .recoveryRequired)
    }

    /// Fails if export can write a file that import would refuse as too
    /// large.
    @Test func aLibraryTooLargeToReadBackIsNotWritten() {
        let library = LibrarySnapshot(categories: [
            .init(id: F.id(100), name: "Long", symbolName: "star.fill", isEmergency: false, phrases: [
                .init(id: F.id(101), text: String(repeating: "a", count: BackupCodec.maximumByteCount)),
            ]),
        ])
        #expect(throws: BackupEncodeError.tooLarge) { try BackupCodec.encode(library) }
    }

    @Test func somethingThatIsNotJSONIsUnreadable() throws {
        let valid = try BackupCodec.encode(F.library)
        #expect(refusal(Data()) == .unreadable)
        #expect(refusal("Hello.") == .unreadable)
        // Cut short, as an interrupted copy would be.
        #expect(refusal(valid.prefix(valid.count / 2)) == .unreadable)
    }

    @Test func jsonThatIsNotABackupIsSaidToBeSo() {
        #expect(refusal("[]") == .notABackup)
        #expect(refusal("42") == .notABackup)
        for scalar in ["true", "false", "null", #""words""#] {
            #expect(refusal(scalar) == .notABackup)
        }
        #expect(refusal("true false") == .unreadable)
        #expect(refusal("{}") == .notABackup)
        #expect(refusal(#"{"format": "something.else", "formatVersion": 1, "categories": []}"#) == .notABackup)
        #expect(refusal(#"{"format": 7, "formatVersion": 1, "categories": []}"#) == .notABackup)
    }

    /// Fails if a newer file is read on a best guess.
    @Test func aBackupFromANewerVersionIsNotGuessedAt() {
        #expect(refusal(#"{"format": "brickson.library", "formatVersion": 2, "categories": []}"#) == .newerVersion)
        #expect(refusal(#"{"categories": {}, "format": "brickson.library", "formatVersion": 2}"#) == .newerVersion)
        #expect(refusal(#"{"format": "brickson.library", "formatVersion": 2, "pages": {}}"#) == .newerVersion)
    }

    @Test(arguments: [
        #"{"format": "brickson.library", "categories": []}"#,
        #"{"format": "brickson.library", "formatVersion": 0, "categories": []}"#,
        #"{"format": "brickson.library", "formatVersion": "1", "categories": []}"#,
        #"{"format": "brickson.library", "formatVersion": 1.5, "categories": []}"#,
        #"{"format": "brickson.library", "formatVersion": 1}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": {}}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"name": "No identity", "symbolName": "star.fill", "isEmergency": false, "phrases": []}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"uuid": "not-a-uuid", "name": "Basics", "symbolName": "star.fill", "isEmergency": false, "phrases": []}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"uuid": "00000000-0000-4000-8000-000000000100", "name": "Basics", "symbolName": "star.fill", "phrases": []}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"uuid": "00000000-0000-4000-8000-000000000100", "name": "Basics", "symbolName": "star.fill", "isEmergency": 0, "phrases": []}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"uuid": "00000000-0000-4000-8000-000000000100", "name": 5, "symbolName": "star.fill", "isEmergency": false, "phrases": []}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"uuid": "00000000-0000-4000-8000-000000000100", "name": "Basics", "symbolName": "star.fill", "isEmergency": false, "phrases": [{"text": "No identity."}]}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"uuid": "00000000-0000-4000-8000-000000000100", "name": "Basics", "symbolName": "star.fill", "isEmergency": false, "phrases": [{"uuid": "00000000-0000-4000-8000-000000000101"}]}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [{"uuid": "00000000-0000-4000-8000-000000000100", "name": "Basics", "symbolName": "star.fill", "isEmergency": false, "phrases": [{"uuid": "00000000-0000-4000-8000-000000000101", "text": null}]}]}"#,
        #"{"format": "brickson.library", "formatVersion": 1, "categories": [], "unexpected": [1, 2, 3]}"#,
    ])
    func aDamagedBackupIsSaidToBeDamaged(json: String) {
        #expect(refusal(json) == .damaged)
    }

    /// Every refusal has a sentence for the family, and none of them claims
    /// something was changed.
    @Test func everyRefusalExplainsItself() {
        let all: [BackupDecodeError] = [.tooLarge, .recoveryRequired, .unreadable, .notABackup, .newerVersion, .damaged]
        for error in all {
            #expect(error.message.hasSuffix("Nothing was changed."), "\(error)")
        }
    }
}
