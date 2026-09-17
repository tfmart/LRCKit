import Foundation

/// An API, response, or publishing-authorization failure.
///
/// An unsuccessful HTTP response includes its status and any server-provided details.
/// A missing lyrics record is an HTTP 404 failure. Lyric parsing failures use
/// ``LRCParseError`` or ``LyricsFileError``; transport failures and cancellation keep
/// their respective error types.
public enum LRCLIBError: Error, Sendable, Equatable {
    /// The response could not be interpreted as a valid HTTP response or request URL.
    case invalidResponse
    /// An unsuccessful HTTP status, optional server problem, and optional rate-limit delay.
    ///
    /// The retry duration is present for HTTP 429 responses. The client retains this cooldown
    /// even when the current request fails.
    case http(statusCode: Int, problem: APIProblem?, retryAfter: Duration?)
    /// A response could not be decoded as the expected JSON value; the associated string explains the issue.
    case decoding(String)
    /// The challenge prefix or hash target is invalid, or no usable solution could be produced.
    case invalidChallenge
    /// The challenge or its token expired before the operation completed. Obtain a fresh challenge.
    case challengeExpired
    /// A solve attempt has already been made on this challenge. Obtain a fresh challenge to try again.
    case challengeAlreadySolved
    /// The token has already authorized an attempted write and cannot be used again.
    case tokenAlreadyUsed
}
