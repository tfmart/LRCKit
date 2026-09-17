import Foundation

/// Additional error details returned by LRCLIB.
///
/// Inspect this value when handling ``LRCLIBError``. Not every error response contains
/// a structured problem; an absent problem does not change the meaning of the HTTP status.
public struct APIProblem: Sendable, Hashable, Decodable {
    /// The numeric error code included in the response body.
    public let code: Int
    /// The server-defined error name, such as `TrackNotFound` or `TooManyRequests`.
    public let name: String
    /// The service-provided explanation of the failure.
    public let message: String
}
