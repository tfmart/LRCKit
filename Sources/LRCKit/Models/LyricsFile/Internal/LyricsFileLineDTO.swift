import Foundation

struct LyricsFileLineDTO: Codable {
    let text: String
    let startMilliseconds: Int64
    let endMilliseconds: Int64?
    let words: [LyricsFileWordDTO]?

    init(_ line: LyricLine) throws {
        text = line.text
        startMilliseconds = try exactMilliseconds(line.start)
        endMilliseconds = try line.end.map(exactMilliseconds)
        words = try line.words.isEmpty ? nil : line.words.map(LyricsFileWordDTO.init)
    }

    func value() throws -> LyricLine {
        try .init(
            text: text, start: .milliseconds(startMilliseconds),
            end: endMilliseconds.map { .milliseconds($0) },
            words: (words ?? []).map { try $0.value() })
    }
}
