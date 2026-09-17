import Foundation

/// A synchronized lyric line with optional word timing and an optional end.
///
/// Positions use `Duration` measured from the beginning of the recording, including word
/// positions. An absent end time remains unknown. Overlaps are permitted; the beginning
/// of another line or word does not determine this value's end.
public struct LyricLine: Sendable, Hashable {
    /// The complete line text used when word highlighting is unavailable.
    public let text: String
    /// The elapsed audio time at which this line begins.
    public let start: Duration
    /// The elapsed audio time at which this item ends, or `nil` if unknown.
    public let end: Duration?
    /// Word or segment timing in the supplied order. An empty array means word timing is unavailable.
    public let words: [LyricWord]

    /// Creates a timed line.
    ///
    /// - Parameters:
    ///   - text: The text to preserve.
    ///   - start: A nonnegative position with exact millisecond precision.
    ///   - end: An optional end at or after the start, also with exact millisecond precision.
    ///   - words: Optional word timing. Include spaces in word text so joining the words reproduces the line.
    /// - Throws: ``ValidationError`` for invalid timing. Use `.milliseconds(...)` to avoid
    ///   floating-point rounding in fractional seconds.
    public init(
        text: String, start: Duration, end: Duration? = nil,
        words: [LyricWord] = []
    ) throws {
        try validateTiming(start: start, end: end)
        self.text = text
        self.start = start
        self.end = end
        self.words = words
    }
}
