import Foundation

/// An error in an LRC document, with the source line where parsing failed.
///
/// Use `line` to locate the input and `reason` to explain the problem to a user editing
/// lyrics. Source line numbers count from one.
public struct LRCParseError: Error, Sendable, Equatable {

    /// The one-based source line number containing the invalid input.
    public let line: Int
    /// The category of parsing failure found on the source line.
    public let reason: Reason
}
