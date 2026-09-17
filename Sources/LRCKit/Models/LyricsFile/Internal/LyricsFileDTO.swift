import Foundation

struct LyricsFileDTO: Codable {
    let version: String
    let metadata: LyricsFileMetadataDTO
    let lines: [LyricsFileLineDTO]?
    let plain: String?

    init(metadata: LyricsFile.Metadata, lines: [LyricLine], plain: PlainLyrics?) throws {
        version = "1.0"
        self.metadata = try LyricsFileMetadataDTO(metadata)
        self.lines = try lines.isEmpty ? nil : lines.map(LyricsFileLineDTO.init)
        self.plain = plain?.text
    }
}
