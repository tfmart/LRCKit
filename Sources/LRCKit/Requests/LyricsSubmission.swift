import Foundation

/// The lyric content to publish for a track.
///
/// Choose one format when creating a ``PublishRequest``. To identify a recording with
/// no vocals, select `instrumental` explicitly.
public enum LyricsSubmission: Sendable, Hashable {
    /// Marks the recording as instrumental, with no vocal lyrics.
    case instrumental
    /// Submits unsynchronized lyrics with their original whitespace and line breaks.
    case plain(PlainLyrics)
    /// Submits line-synchronized LRC, optionally accompanied by a separate plain-text version.
    case synced(SyncedLyrics, plain: PlainLyrics? = nil)
    /// Submits a Lyricsfile document containing plain, line-synchronized, or word-synchronized lyrics.
    case lyricsFile(LyricsFile)
}
