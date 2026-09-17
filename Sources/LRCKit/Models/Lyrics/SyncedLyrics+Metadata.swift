import Foundation

extension SyncedLyrics {
    /// A metadata tag found in an LRC document.
    ///
    /// Recognized tags have named cases. Other tags retain their original name and value
    /// in `tag(name:value:)`. Tags remain in source order in ``SyncedLyrics/metadata``.
    public enum Metadata: Sendable, Hashable {
        /// The track title from a `ti` tag.
        case title(String)
        /// The artist name from an `ar` tag.
        case artist(String)
        /// The album name from an `al` tag.
        case album(String)
        /// The LRC creator or editor from a `by` tag.
        case author(String)
        /// The signed timing adjustment from an `offset` tag; it is not applied to stored timestamps.
        case offset(Duration)
        /// An unrecognized tag, preserving its name and value.
        case tag(name: String, value: String)
    }
}
