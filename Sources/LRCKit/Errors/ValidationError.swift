import Foundation

/// A value does not satisfy the requirements of a model or request.
///
/// Handle these errors when accepting track information, constructing timed lyrics,
/// or configuring a client. The invalid value is rejected before it is used in a request.
public enum ValidationError: Error, Sendable, Equatable {
    /// A required field is empty or contains only whitespace; the associated string identifies it.
    case emptyField(String)
    /// A track identifier is zero or negative.
    case invalidTrackID
    /// A duration is out of range or cannot be expressed at the precision required by its format.
    case invalidDuration
    /// A lyric position is negative or a timestamp cannot be parsed.
    case invalidTimestamp
    /// A lyric line or word ends before it begins.
    case endBeforeStart
    /// A client setting or identity field is invalid; the associated string explains the issue.
    case invalidConfiguration(String)
}
