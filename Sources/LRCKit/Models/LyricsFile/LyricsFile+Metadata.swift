import Foundation

extension LyricsFile {
    /// Track information and optional timing settings in a Lyricsfile document.
    ///
    /// A document requires a title and artist. The other fields can be omitted when unknown.
    /// An instrumental document must omit lyric content or contain only empty lyrics.
    public struct Metadata: Sendable, Hashable {
        /// The title of the recording.
        public let title: String
        /// The primary artist name.
        public let artist: String
        /// The album name, when known.
        public let album: String?
        /// The nonnegative recording length, when known.
        public let duration: Duration?
        /// A signed global offset preserved from the file. Its playback meaning is not yet defined by the draft.
        public let offset: Duration?
        /// The primary lyric language, conventionally an ISO 639-1 code such as `en`.
        public let language: String?
        /// Whether the recording has no vocal lyrics.
        public let instrumental: Bool

        /// Creates Lyricsfile metadata.
        ///
        /// - Parameters:
        ///   - title: The recording title.
        ///   - artist: The primary artist name.
        ///   - album: An optional album name.
        ///   - duration: An optional nonnegative track length with exact millisecond precision.
        ///   - offset: An optional signed offset with exact millisecond precision. Omit unless your reader and writer agree on its meaning.
        ///   - language: An optional language code.
        ///   - instrumental: Whether the recording has no vocal lyrics; defaults to `false`.
        /// - Throws: ``ValidationError`` if a time value cannot be represented as signed 64-bit
        ///   milliseconds or the recording duration is negative.
        public init(
            title: String, artist: String, album: String? = nil,
            duration: Duration? = nil, offset: Duration? = nil,
            language: String? = nil, instrumental: Bool = false
        ) throws {
            if let duration {
                guard duration >= .zero else { throw ValidationError.invalidDuration }
                _ = try exactMilliseconds(duration)
            }
            if let offset { _ = try exactMilliseconds(offset) }
            self.title = title
            self.artist = artist
            self.album = album
            self.duration = duration
            self.offset = offset
            self.language = language
            self.instrumental = instrumental
        }
    }
}
