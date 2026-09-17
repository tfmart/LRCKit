import Foundation

/// A Lyricsfile document cannot be read or created.
///
/// These errors distinguish unsupported format versions, invalid content, and input
/// size limits. Correct the source document or choose a supported format before retrying.
public enum LyricsFileError: Error, Sendable, Equatable {
    /// The version string is unsupported. The associated value is the version found in the document.
    case unsupportedVersion(String)
    /// The YAML structure, content, or timing is invalid; the associated string describes the issue.
    case invalidDocument(String)
    /// A document marked instrumental contains nonempty plain or synchronized lyrics.
    case instrumentalContainsLyrics
    /// The YAML source exceeds the 2,000,000-byte UTF-8 input limit.
    case documentTooLarge
}
