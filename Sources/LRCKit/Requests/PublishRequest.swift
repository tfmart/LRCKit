import Foundation

/// A validated combination of track metadata and lyrics to publish.
///
/// Create a request and pass it to ``LRCLIBClient``. Empty plain text and empty
/// synchronized lyrics are rejected; choose ``LyricsSubmission/instrumental`` for a
/// recording without vocal lyrics.
public struct PublishRequest: Sendable, Hashable {
    /// The recording that these lyrics describe.
    public let track: TrackMetadata
    /// The lyric content or instrumental designation to submit.
    public let lyrics: LyricsSubmission

    /// Creates a lyrics submission.
    ///
    /// - Parameters:
    ///   - track: The complete track metadata required by LRCLIB.
    ///   - lyrics: The lyric format to submit, or an instrumental designation.
    /// - Throws: ``ValidationError`` when plain text is blank or synchronized lyrics contain no lines.
    public init(track: TrackMetadata, lyrics: LyricsSubmission) throws {
        switch lyrics {
        case .plain(let plain):
            try requireText(plain.text, field: "plainLyrics")
        case .synced(let synced, _):
            guard !synced.lines.isEmpty else { throw ValidationError.emptyField("syncedLyrics") }
        case .instrumental, .lyricsFile: break
        }
        self.track = track
        self.lyrics = lyrics
    }
}
