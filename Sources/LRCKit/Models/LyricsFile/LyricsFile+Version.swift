import Foundation

extension LyricsFile {
    /// The Lyricsfile format versions supported by LRCKit.
    public enum Version: String, Sendable, Hashable {
        /// The Lyricsfile 1.0 draft format.
        case v1 = "1.0"
    }
}
