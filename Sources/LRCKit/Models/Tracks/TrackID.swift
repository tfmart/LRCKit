import Foundation

/// A positive identifier assigned to a lyric record by LRCLIB.
///
/// Obtain identifiers from ``LyricsRecord/id`` and use them to fetch or report a specific
/// record. Encoding and decoding use a single JSON integer.
public struct TrackID: Sendable, Hashable, Codable, CustomStringConvertible {
    /// The positive integer identifier assigned by LRCLIB.
    public let value: Int

    /// Creates an identifier from an integer.
    ///
    /// - Parameter value: A positive LRCLIB record identifier.
    /// - Throws: ``ValidationError`` if the integer is zero or negative.
    public init(_ value: Int) throws {
        guard value > 0 else { throw ValidationError.invalidTrackID }
        self.value = value
    }

    /// The identifier written as a decimal string.
    public var description: String { String(value) }

    /// Decodes and validates a single integer identifier.
    ///
    /// - Parameter decoder: The decoder containing the integer.
    /// - Throws: A decoding error for noninteger input, or ``ValidationError`` for a nonpositive identifier.
    public init(from decoder: any Decoder) throws {
        try self.init(decoder.singleValueContainer().decode(Int.self))
    }

    /// Encodes the identifier as a single integer.
    ///
    /// - Parameter encoder: The encoder receiving the identifier.
    /// - Throws: An error from the supplied encoder.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}
