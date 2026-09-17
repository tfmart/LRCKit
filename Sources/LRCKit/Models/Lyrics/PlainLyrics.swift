import Foundation

/// Unsynchronized lyric text with preserved line breaks and whitespace.
///
/// Use `text` for display or export. Empty text is allowed in this model, but a plain-text
/// ``PublishRequest`` requires nonblank content.
public struct PlainLyrics: Sendable, Hashable {
    /// The original text, including blank lines, annotations, and whitespace.
    public let text: String

    /// Creates plain lyrics from text without trimming or altering the content.
    ///
    /// - Parameter text: The text to preserve.
    public init(_ text: String) { self.text = text }
}
