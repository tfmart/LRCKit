import Foundation

/// A timed word or text segment within a lyric line.
///
/// Positions use `Duration` measured from the beginning of the recording, including word
/// positions. An absent end time remains unknown. Overlaps are permitted; the beginning
/// of another line or word does not determine this value's end.
public struct LyricWord: Sendable, Hashable {
    /// The segment text, including whitespace needed to reconstruct the line.
    public let text: String
    /// The elapsed audio time at which this segment begins.
    public let start: Duration
    /// The elapsed audio time at which this item ends, or `nil` if unknown.
    public let end: Duration?

    /// Creates a timed word or segment.
    ///
    /// - Parameters:
    ///   - text: The text to preserve.
    ///   - start: A nonnegative position with exact millisecond precision.
    ///   - end: An optional end at or after the start, also with exact millisecond precision.
    /// - Throws: ``ValidationError`` for invalid timing. Use `.milliseconds(...)` to avoid
    ///   floating-point rounding in fractional seconds.
    public init(text: String, start: Duration, end: Duration? = nil) throws {
        try validateTiming(start: start, end: end)
        self.text = text
        self.start = start
        self.end = end
    }
}
