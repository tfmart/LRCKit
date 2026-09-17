import Foundation

/// The service address and request preferences for a lyrics client.
///
/// The defaults target LRCLIB's public API, wait 250 milliseconds between requests,
/// and retry a rate-limited read up to twice. The server's `Retry-After` delay takes
/// precedence when it is longer than the configured spacing.
public struct ClientConfiguration: Sendable {
    /// The application identity included with each request.
    public let identity: ClientIdentity
    /// The API root URL, including its `/api` path.
    public let baseURL: URL
    /// The minimum delay between a completed request and the next request.
    public let requestSpacing: Duration
    /// The maximum number of additional attempts after a read receives HTTP 429.
    public let maximumRateLimitRetries: Int

    /// Creates a client configuration.
    ///
    /// - Parameters:
    ///   - identity: The name, version, and contact information of your application.
    ///   - baseURL: An HTTP or HTTPS API root. Defaults to `https://lrclib.net/api`.
    ///   - requestSpacing: A delay from 200 milliseconds through 60 seconds. Defaults to 250 milliseconds.
    ///   - maximumRateLimitRetries: A nonnegative retry count for rate-limited reads. Use zero to disable retries.
    /// - Throws: ``ValidationError`` if a setting is invalid. The URL must include a host
    ///   and must not contain credentials, a query, or a fragment.
    public init(
        identity: ClientIdentity,
        baseURL: URL = URL(string: "https://lrclib.net/api")!,
        requestSpacing: Duration = .milliseconds(250),
        maximumRateLimitRetries: Int = 2
    ) throws {
        guard let components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false),
            ["http", "https"].contains(components.scheme?.lowercased() ?? ""),
            components.host?.isEmpty == false, components.user == nil, components.password == nil,
            components.query == nil, components.fragment == nil
        else {
            throw ValidationError.invalidConfiguration(
                "The base URL must be an HTTP(S) URL without credentials, query, or fragment")
        }
        guard requestSpacing >= .milliseconds(200), requestSpacing <= .seconds(60) else {
            throw ValidationError.invalidConfiguration(
                "Request spacing must be between 200 milliseconds and 60 seconds")
        }
        guard maximumRateLimitRetries >= 0 else {
            throw ValidationError.invalidConfiguration("The retry count cannot be negative")
        }
        self.identity = identity
        self.baseURL = baseURL
        self.requestSpacing = requestSpacing
        self.maximumRateLimitRetries = maximumRateLimitRetries
    }
}
