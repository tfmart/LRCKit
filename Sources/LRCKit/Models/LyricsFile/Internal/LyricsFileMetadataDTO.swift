import Foundation

struct LyricsFileMetadataDTO: Codable {
    let title: String
    let artist: String
    let album: String?
    let durationMilliseconds: Int64?
    let offsetMilliseconds: Int64?
    let language: String?
    let instrumental: Bool?

    init(_ metadata: LyricsFile.Metadata) throws {
        title = metadata.title
        artist = metadata.artist
        album = metadata.album
        durationMilliseconds = try metadata.duration.map(exactMilliseconds)
        offsetMilliseconds = try metadata.offset.map(exactMilliseconds)
        language = metadata.language
        instrumental = metadata.instrumental
    }

    func value() throws -> LyricsFile.Metadata {
        try .init(
            title: title, artist: artist, album: album,
            duration: durationMilliseconds.map { .milliseconds($0) },
            offset: offsetMilliseconds.map { .milliseconds($0) }, language: language,
            instrumental: instrumental ?? false)
    }
}
