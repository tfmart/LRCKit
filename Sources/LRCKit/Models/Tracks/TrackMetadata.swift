import Foundation

/// The complete track information required to publish lyrics.
///
/// Use this value with ``PublishRequest``. The album field is required when publishing,
/// but may be an empty string if the album is unknown.
public struct TrackMetadata: Sendable, Hashable {
    /// The title of the track.
    public let title: String
    /// The name of the artist.
    public let artist: String
    /// The album name, or an empty string when unknown.
    public let album: String
    /// The track length, between 1 and 3600 seconds.
    public let duration: Duration

    /// Creates track metadata for a submission.
    ///
    /// - Parameters:
    ///   - title: A nonblank track title.
    ///   - artist: A nonblank artist name.
    ///   - album: The album name, or an empty string if unknown.
    ///   - duration: The track length, between 1 and 3600 seconds.
    /// - Throws: ``ValidationError`` if the title or artist is blank, or the duration is out of range.
    public init(title: String, artist: String, album: String, duration: Duration) throws {
        try requireText(title, field: "title")
        try requireText(artist, field: "artist")
        try validateTrackDuration(duration)
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
    }
}
