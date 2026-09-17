import Foundation

/// An HTTP response returned by a custom transport.
///
/// Use this value when implementing ``HTTPTransport``. Header lookup is case-insensitive;
/// include `Retry-After` when providing a rate-limit response.
public struct HTTPResponse: Sendable {
    /// The HTTP status code returned by the service.
    public let statusCode: Int
    /// The response body as received from the service.
    public let body: Data
    private let headers: [String: String]

    /// Creates a transport response.
    ///
    /// - Parameters:
    ///   - statusCode: The HTTP status code.
    ///   - headers: Response headers. Names are matched without case sensitivity.
    ///   - body: The response bytes, or empty data for a response without a body.
    public init(statusCode: Int, headers: [String: String] = [:], body: Data = Data()) {
        self.statusCode = statusCode
        self.body = body
        self.headers = headers.reduce(into: [:]) { $0[$1.key.lowercased()] = $1.value }
    }

    /// Looks up a response header without case sensitivity.
    ///
    /// - Parameter name: The header name, such as `Retry-After`.
    /// - Returns: The header value, or `nil` if absent.
    public func header(_ name: String) -> String? { headers[name.lowercased()] }
}
