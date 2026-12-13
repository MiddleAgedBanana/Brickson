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
        String(repeating: "A long phrase that keeps going. ", count: 60),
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
    static func uncheckedData(_ library: LibrarySnapshot) throws -> Data {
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

    /// Extensions in each object are ignored even when they contain nested
    /// values. The optional UTF-8 mark counts towards the file size.
    @Test func extensionsAndByteOrderMarkAreAcceptedAtEveryLevel() throws {
        let json = """
        {"format":"brickson.library","formatVersion":1,"extra":[{"version":2}],
        "categories":[{"uuid":"\(F.basicsID)","name":"Basics","symbolName":"star",
        "other":null,"isEmergency":false,"phrases":[{"flag":{"nested":true},
        "uuid":"\(F.id(101))","text":"Hello."}]}]}
        """
        for prefix in [Data(), Data([0xEF, 0xBB, 0xBF])] {
            let data = prefix + Data(json.utf8)
            let restored = try BackupCodec.decode(data)
            #expect(restored.categories.first?.phrases.first == F.basics.phrases.first)
            let longer = json.replacingOccurrences(of: "Hello.", with: String(repeating: "z", count: 2_001))
            let recovery = try #require(try recovery(prefix + Data(longer.utf8)))
            #expect(recovery.originalData == prefix + Data(longer.utf8))
        }
    }

    @Test func aFileTooLargeIsRefusedBeforeReading() {
        let data = Data(repeating: UInt8(ascii: " "), count: BackupCodec.maximumByteCount + 1)
        #expect(refusal(data) == .tooLarge)
    }

    /// Every file the writer saves opens: a picture name restore refuses
    /// is one the writer refuses too, and a library that already holds one
    /// is named as the thing to fix. Fails if the writer saves a picture
    /// name of 257 Unicode scalars or refuses one of 256, if restore takes
    /// the longer one, or if a restore into a library holding one is
    /// refused for another reason.
    @Test func aPictureNameRestoreRefusesIsNeverWritten() throws {
        var library = F.library
        library.categories[0].symbolName = String(repeating: "a", count: LibraryRules.maximumCategoryNameScalars)
        _ = try BackupCodec.encode(library)
        #expect(RestoreChoices(backup: library, library: F.library, starter: nil, restBoard: nil).add.refusal != .symbolNameTooLong)
        library.categories[0].symbolName += "a"
        #expect(throws: BackupEncodeError.symbolNameTooLong) { try BackupCodec.encode(library) }
        let file = RestoreChoices(backup: library, library: F.library, starter: nil, restBoard: nil)
        #expect(file.add == .refused(.symbolNameTooLong))
        #expect(file.replace == .refused(.symbolNameTooLong))
        let into = RestoreChoices(backup: F.library, library: library, starter: nil, restBoard: nil)
        #expect(into.add == .refused(.rejected(.existingSymbolNameTooLongForRestore)))
    }

    /// A compact file can fit on disk, and pass the reader's quick size
    /// check, while the same words in Brickson's indented v1 file would be
    /// too large. It must use recovery, which only the writer's exact
    /// check can tell: a quote counts one byte in the quick check and two
    /// once written.
    @Test func compactFileMustFitAfterFormatting() throws {
        let words = String(repeating: "\"", count: 1_000)
        // 4,050 phrases, at most `LibraryRules.mostPhrasesInACategory` in
        // each category: eight of 500 and one of 50.
        let library = LibrarySnapshot(categories: (0..<9).map { number in
            category(number, phraseTexts: Array(repeating: words, count: number < 8 ? 500 : 50))
        })
        let data = try Self.uncheckedData(library)
        #expect(data.count < BackupCodec.maximumByteCount)
        #expect(try BackupRecovery.inspect(data).isWithinInteractiveBudget)
        #expect(throws: BackupEncodeError.tooLarge) { try BackupCodec.encode(library) }
        let indexed = try #require(try recovery(data))
        #expect(indexed.phraseCount == 4_050)
        #expect(try indexed.part(at: 0).snapshot.phraseCount == BackupRecovery.maximumPhrasesPerPart)
        #expect(try indexed.part(at: indexed.partCount - 1).snapshot.phraseCount == 50)
        #expect(indexed.originalData == data)
    }

    /// Neither escaping nor combining all the scalars into one character
    /// can bypass the editor's budget. Valid neighbours stay available.
    @Test func checkDecodedWordsBeforePlanning() throws {
        let escaped = String(repeating: "\\u0061", count: MessageComposer.maximumLength + 1)
        let json = """
        {"format":"brickson.library","formatVersion":1,"categories":[{
        "uuid":"\(F.basicsID)","name":"Basics","symbolName":"star","isEmergency":false,
        "phrases":[{"uuid":"\(F.id(1))","text":"\(escaped)"}]}]}
        """
        #expect(refusal(json) == .recoveryRequired)
        // One character of one scalar too many: within every other limit,
        // so only the scalar check refuses it.
        let oneScalarTooMany = "a" + String(repeating: "\u{301}", count: MessageComposer.maximumScalarsPerCharacter)
        #expect(oneScalarTooMany.count == 1)
        #expect(oneScalarTooMany.unicodeScalars.count == MessageComposer.maximumScalarsPerCharacter + 1)
        #expect(oneScalarTooMany.utf8.count < MessageComposer.maximumUTF8Bytes)
        for text in [
            String(repeating: "x", count: 2_001),
            String(repeating: "x", count: BackupRecovery.maximumTextBytesPerPart + 1),
            "a" + String(repeating: "\u{301}", count: MessageComposer.maximumUTF8Bytes),
            oneScalarTooMany,
        ] {
            let library = LibrarySnapshot(categories: [category(0, phraseTexts: ["Before", text, "After"])])
            let bytes = try Self.uncheckedData(library)
            let indexed = try #require(try recovery(bytes))
            #expect(indexed.partCount == 3)
            #expect(try indexed.part(at: 0).snapshot.categories[0].phrases[0].text == "Before")
            #expect(throws: BackupDecodeError.phraseTooLong) { try indexed.part(at: 1) }
            #expect(try indexed.part(at: 2).snapshot.categories[0].phrases[0].text == "After")
            #expect(indexed.originalData == bytes)
            #expect(throws: BackupEncodeError.phraseTooLong) { try BackupCodec.encode(library) }
        }

        // The control: a character of exactly the most scalars opens in
        // one step, byte for byte.
        let atTheLimit = "a" + String(repeating: "\u{301}", count: MessageComposer.maximumScalarsPerCharacter - 1)
        #expect(atTheLimit.unicodeScalars.count == MessageComposer.maximumScalarsPerCharacter)
        let library = LibrarySnapshot(categories: [category(0, phraseTexts: ["Before", atTheLimit, "After"])])
        let bytes = try Self.uncheckedData(library)
        guard case .ordinary(let restored) = try BackupCodec.contents(bytes) else {
            Issue.record("Expected a character of the most scalars to open in one step")
            return
        }
        #expect(restored == library)
        #expect(Array(restored.categories[0].phrases[1].text.utf8) == Array(atTheLimit.utf8))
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
            category(0, phraseTexts: [String(repeating: "👨‍👩‍👧‍👦", count: MessageComposer.maximumLength)]),
        ])
        let longest = String(repeating: "x", count: 2_000)
        let moreText = LibrarySnapshot(categories: [
            category(0, phraseTexts: Array(repeating: longest, count: 500)),
            category(1, phraseTexts: Array(repeating: longest, count: 500)),
            category(2, phraseTexts: Array(repeating: longest, count: 100)),
        ])

        for legacy in [moreCategories, moreInOneCategory, morePhrases, longerField, moreText] {
            let encoded = try BackupCodec.encode(legacy)
            #expect(try BackupCodec.decode(encoded) == legacy)
            #expect(try BackupCodec.encode(BackupCodec.decode(encoded)) == encoded)
        }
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
    ])
    func aDamagedBackupIsSaidToBeDamaged(json: String) {
        #expect(refusal(json) == .damaged)
    }

    /// Every refusal has a sentence for the family, and none of them claims
    /// something was changed.
    @Test func everyRefusalExplainsItself() {
        let all: [BackupDecodeError] = [.tooLarge, .recoveryRequired, .unreadable, .notABackup, .newerVersion, .damaged]
        #expect(BackupDecodeError.phraseTooLong.message.contains("file is unchanged"))
        for error in all {
            #expect(error.message.hasSuffix("Nothing was changed."), "\(error)")
        }
    }
}
