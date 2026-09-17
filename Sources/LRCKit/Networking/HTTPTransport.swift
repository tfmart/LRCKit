import Foundation

/// A customizable way to send the client's HTTP requests.
///
/// Implement this protocol to use another networking service or provide test responses.
/// Return HTTP responses for all status codes, including errors, so the client can handle
/// rate limits and API problems. Transport failures may throw.
///
/// Conformances must be safe to share between tasks and should stop network work when
/// the calling task is cancelled.
public protocol HTTPTransport: Sendable {
    /// Sends an HTTP request and returns its status, headers, and body.
    ///
    /// - Parameter request: The prepared request, including headers and any encoded body.
    /// - Returns: An HTTP response, including non-success status codes.
    /// - Throws: A transport error or `CancellationError` when the request cannot complete.
    func send(_ request: URLRequest) async throws -> HTTPResponse
}
