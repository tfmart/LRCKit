import Foundation

/// Metadata used to find the best lyrics match for a track.
///
/// Title and artist are required. Including the album and duration helps distinguish
/// recordings with the same name. Use this query with ``LRCLIBClient`` for a single best
/// match; use ``LyricsSearch`` to retrieve a list of candidates.
public struct TrackQuery: Sendable, Hashable {
    /// The track title to match.
    public let title: String
    /// The artist name to match.
    public let artist: String
    /// The album name, or `nil` when it is unknown.
    public let album: String?
    /// The track length, or `nil` when it is unknown.
    public let duration: Duration?

    /// Creates a best-match query.
    ///
    /// - Parameters:
    ///   - title: A nonblank track title.
    ///   - artist: A nonblank artist name.
    ///   - album: The album name, when available.
    ///   - duration: The track length, when available; it must be between 1 and 3600 seconds.
    /// - Throws: ``ValidationError`` if a required field is blank or the duration is out of range.
    public init(title: String, artist: String, album: String? = nil, duration: Duration? = nil) throws {
        try requireText(title, field: "title")
        try requireText(artist, field: "artist")
        if let duration { try validateTrackDuration(duration) }
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
    }
}
