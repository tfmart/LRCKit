import Foundation

struct LyricsFileWordDTO: Codable {
    let text: String
    let startMilliseconds: Int64
    let endMilliseconds: Int64?

    init(_ word: LyricWord) throws {
        text = word.text
        startMilliseconds = try exactMilliseconds(word.start)
        endMilliseconds = try word.end.map(exactMilliseconds)
    }

    func value() throws -> LyricWord {
        try .init(
            text: text, start: .milliseconds(startMilliseconds),
            end: endMilliseconds.map { .milliseconds($0) })
    }
}
