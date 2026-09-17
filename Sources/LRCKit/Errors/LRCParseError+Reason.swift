import Foundation

extension LRCParseError {
    /// The kind of invalid input encountered while parsing LRC text.
    public enum Reason: Sendable, Equatable {
        /// A bracketed tag is incomplete or lacks its expected name and value.
        case malformedTag
        /// A timestamp is malformed, exceeds the supported range, or has more than three fractional digits.
        case invalidTimestamp
        /// An offset tag does not contain a signed integer number of milliseconds.
        case invalidOffset
        /// Text appears without a timestamp, or a constructed LRC line contains a line break.
        case untimedText
    }
}
