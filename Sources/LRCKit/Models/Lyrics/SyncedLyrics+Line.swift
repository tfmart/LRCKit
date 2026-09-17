import Foundation

extension SyncedLyrics {
    /// A single LRC cue containing a playback position and lyric text.
    ///
    /// A blank `text` value can mark a pause or clear lyrics from the display. LRC cues do
    /// not include an explicit end time.
    public struct Line: Sendable, Hashable {
        /// The nonnegative elapsed audio time at which this cue begins.
        public let timestamp: Duration
        /// The lyric text for this cue, including any leading or trailing spaces.
        public let text: String

        /// Creates one timed LRC line.
        ///
        /// - Parameters:
        ///   - timestamp: A nonnegative position with exact millisecond precision; use `.milliseconds(...)`.
        ///   - text: A single line of text. An empty string is permitted.
        /// - Throws: ``ValidationError`` for an invalid position, or ``LRCParseError`` if the text contains a line break.
        public init(timestamp: Duration, text: String) throws {
            guard !text.contains(where: \.isNewline) else {
                throw LRCParseError(line: 1, reason: .untimedText)
            }
            try validateTiming(start: timestamp, end: nil)
            self.timestamp = timestamp
            self.text = text
        }
    }
}
