import Foundation

/// An HTTP transport that uses a Foundation URL session.
///
/// The default client uses this transport with the shared session. Supply your own session
/// to customize caching, timeouts, or other Foundation networking preferences.
public struct URLSessionTransport: HTTPTransport {
    private let session: URLSession

    /// Creates a transport using a URL session.
    ///
    /// - Parameter session: The session to use. Defaults to `URLSession.shared`.
    public init(session: URLSession = .shared) { self.session = session }

    /// Sends a request through the configured URL session.
    ///
    /// - Parameter request: The HTTP request to send.
    /// - Returns: The complete HTTP response, including non-success status codes.
    /// - Throws: A Foundation networking error, or ``LRCLIBError`` if the result is not HTTP.
    ///   Cancelling the calling task cancels the URL session request.
    public func send(_ request: URLRequest) async throws -> HTTPResponse {
        let (body, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw LRCLIBError.invalidResponse }
        var headers: [String: String] = [:]
        for (key, value) in response.allHeaderFields {
            if let key = key as? String, let value = value as? String { headers[key] = value }
        }
        return HTTPResponse(statusCode: response.statusCode, headers: headers, body: body)
    }
}
