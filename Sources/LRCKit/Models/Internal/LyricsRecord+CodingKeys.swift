import Foundation

extension LyricsRecord {
    enum CodingKeys: String, CodingKey {
        case id, trackName, artistName, albumName, duration, instrumental, plainLyrics, syncedLyrics, lyricsfile
    }
}
