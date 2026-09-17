import Foundation
import Testing

@testable import LRCKit

struct LyricsFileTests {
    @Test func typedWordsOverlapAndRawDocumentArePreserved() throws {
        let file = try LyricsFile(yaml: sampleYAML)
        #expect(file.version == .v1)
        #expect(file.metadata.duration == .milliseconds(123456))
        #expect(file.metadata.offset == .milliseconds(-100))
        #expect(file.lines[0].start == .milliseconds(1200))
        #expect(file.lines[0].end == .milliseconds(2800))
        #expect(file.lines[1].start < file.lines[0].end ?? .zero)
        #expect(file.lines[0].words.map(\.text).joined() == file.lines[0].text)
        #expect(file.lines[0].words[1].end == nil)
        #expect(file.plain?.text.hasPrefix("[Verse]\n") == true)
        #expect(file.yaml == sampleYAML)
        let written = try LyricsFile(metadata: file.metadata, lines: file.lines, plain: file.plain)
        let reparsed = try LyricsFile(yaml: written.yaml)
        #expect(reparsed.metadata == file.metadata)
        #expect(reparsed.lines == file.lines)
        #expect(reparsed.plain == file.plain)
    }

    @Test(arguments: [
        "version: '2.0'\nmetadata: {title: X, artist: Y}",
        "version: 1.0\nmetadata: {title: X, artist: Y}",
        "version: '1.0'\nversion: '1.0'\nmetadata: {title: X, artist: Y}",
        "version: '1.0'\nmetadata: {title: X, artist: Y, instrumental: true}\nplain: text",
        "version: '1.0'\nmetadata: {title: X, artist: Y}\nlines: [{text: X, start_ms: -1}]",
        "version: '1.0'\nmetadata: {title: X, artist: Y}\nlines: [{text: X, start_ms: 10, end_ms: 9}]",
        "version: '1.0'\nmetadata: {title: X, artist: Y}\nplain: !custom text",
        "version: '1.0'\nmetadata: {title: &title X, artist: *title}",
        "version: '1.0'\nmetadata: {title: X, artist: Y}\n---\nversion: '1.0'",
    ])
    func invalidDocumentsThrow(yaml: String) {
        #expect(throws: LyricsFileError.self) { try LyricsFile(yaml: yaml) }
    }

    @Test func instrumentalAndMissingEnds() throws {
        let metadata = try LyricsFile.Metadata(title: "Instrumental", artist: "Artist", instrumental: true)
        let file = try LyricsFile(metadata: metadata)
        #expect(try LyricsFile(yaml: file.yaml).metadata.instrumental)
        #expect(throws: LyricsFileError.instrumentalContainsLyrics) {
            try LyricsFile(metadata: metadata, plain: PlainLyrics("Words"))
        }
        let word = try LyricWord(text: "Word", start: .seconds(1))
        let line = try LyricLine(text: "Word", start: .seconds(1), words: [word])
        #expect(line.end == nil)
        #expect(throws: ValidationError.endBeforeStart) {
            try LyricWord(text: "X", start: .seconds(2), end: .seconds(1))
        }
    }
}
