import Foundation
import Testing

@testable import LRCKit

struct SyncedLyricsTests {
    @Test func repeatedTimestampsOffsetsWhitespaceAndBlankCues() throws {
        let source =
            "\u{FEFF}[ti:Example]\r\n[offset:-250]\r\n[00:03.5][00:01.234]  Hello  \r\n[00:03.500]Other\r\n[00:04]\r\n"
        let lyrics = try SyncedLyrics(lrc: source)
        #expect(
            lyrics.lines.map(\.timestamp) == [
                .milliseconds(1234), .milliseconds(3500), .milliseconds(3500), .seconds(4),
            ])
        #expect(lyrics.lines[0].text == "  Hello  ")
        #expect(lyrics.offset == .milliseconds(-250))
        #expect(lyrics.lines(at: .zero).isEmpty)
        #expect(lyrics.lines(at: .milliseconds(3500)).map(\.text) == ["  Hello  ", "Other"])
        #expect(lyrics.lines(at: .seconds(4)).map(\.text) == [""])
        #expect(lyrics.lrc == source)
    }

    @Test(arguments: [
        "[00:60.00]text", "[00:01.1234]text", "[00:01.]text", "[00:xx]text", "[99999999999999999999:00]text",
        "[offset:nope]", "untimed text", "[broken",
    ])
    func malformedInputThrows(source: String) {
        #expect(throws: LRCParseError.self) { try SyncedLyrics(lrc: source) }
    }

    @Test func typedConstructionRoundTripsAndUsesBuiltinDuration() throws {
        let lines = [
            try SyncedLyrics.Line(timestamp: .milliseconds(120001), text: "Later"),
            try SyncedLyrics.Line(timestamp: .milliseconds(1234), text: "[Chorus]"),
        ]
        let lyrics = try SyncedLyrics(lines: lines)
        #expect(try SyncedLyrics(lrc: lyrics.lrc).lines == lyrics.lines)
        #expect(lyrics.lines[0].timestamp == .milliseconds(1234))
        #expect(throws: ValidationError.self) { try SyncedLyrics.Line(timestamp: .seconds(-1), text: "Invalid") }
        #expect(throws: ValidationError.self) {
            try SyncedLyrics.Line(timestamp: .microseconds(1), text: "Too precise for LRC")
        }
    }

    @Test func lrcMetadataAndEmptyDocument() throws {
        let lyrics = try SyncedLyrics(lrc: "[ar:Artist]\n[al:Album]\n[by:Author]\n[custom:value]\n[00:01]One")
        #expect(
            lyrics.metadata == [
                .artist("Artist"), .album("Album"), .author("Author"), .tag(name: "custom", value: "value"),
            ])
        #expect(try SyncedLyrics(lrc: "").lines.isEmpty)
    }
}
