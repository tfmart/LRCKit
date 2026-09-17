import Foundation

/// A track and its available lyrics returned by LRCLIB.
///
/// A record can contain plain text, synchronized LRC, a Lyricsfile document, or an
/// instrumental designation. Inspect the optional lyric properties to choose the
/// format your player supports. The plain-text version may contain annotations that
/// are absent from the synchronized version.
public struct LyricsRecord: Sendable, Hashable, Identifiable, Decodable {
    /// The LRCLIB identifier used to retrieve or report this record.
    public let id: TrackID
    /// The track title reported by the service.
    public let title: String
    /// The artist name reported by the service.
    public let artist: String
    /// The album name reported by the service.
    public let album: String
    /// The length of the recording.
    public let duration: Duration
    /// Whether the service identifies this recording as having no vocal lyrics.
    public let instrumental: Bool
    /// The unsynchronized text, when included in the response.
    public let plainLyrics: PlainLyrics?
    /// The parsed line-synchronized LRC, when included in the response.
    public let syncedLyrics: SyncedLyrics?
    /// The parsed Lyricsfile document, or `nil` for a response that omits this format.
    public let lyricsFile: LyricsFile?

    /// Decodes a record and parses its available lyric formats.
    ///
    /// - Parameter decoder: A decoder containing LRCLIB's record response.
    /// - Throws: A decoding error for an invalid response shape, ``ValidationError`` for invalid
    ///   track values, or ``LRCParseError`` or ``LyricsFileError`` for malformed lyric content.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(TrackID.self, forKey: .id)
        title = try values.decode(String.self, forKey: .trackName)
        artist = try values.decode(String.self, forKey: .artistName)
        album = try values.decode(String.self, forKey: .albumName)
        duration = try trackDuration(seconds: values.decode(Double.self, forKey: .duration))
        instrumental = try values.decode(Bool.self, forKey: .instrumental)
        plainLyrics = try values.decodeIfPresent(String.self, forKey: .plainLyrics).map(PlainLyrics.init)
        syncedLyrics = try values.decodeIfPresent(String.self, forKey: .syncedLyrics).map { try SyncedLyrics(lrc: $0) }
        lyricsFile = try values.decodeIfPresent(String.self, forKey: .lyricsfile).map { try LyricsFile(yaml: $0) }
    }
}
