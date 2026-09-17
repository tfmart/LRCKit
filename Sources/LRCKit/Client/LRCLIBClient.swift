import Foundation

/// Fetch, search, publish, and report lyrics on LRCLIB.
///
/// Create a client with your application's identity, then use its asynchronous methods
/// from any task. Reuse the same client for one service so request pacing and rate-limit
/// cooldowns apply consistently across calls.
///
/// ```swift
/// let identity = try ClientIdentity(name: "My App", version: "1.0", contact: "https://example.com")
/// let client = LRCLIBClient(configuration: try ClientConfiguration(identity: identity))
/// let results = try await client.search(.keyword("track artist"))
/// ```
///
/// Cancelling a calling task cancels its pending work. Reads may retry rate-limited
/// requests according to the configuration; publishing and flagging are never retried automatically.
public struct LRCLIBClient: Sendable {
    /// The service address, application identity, and request pacing used by this client.
    public let configuration: ClientConfiguration
    private let gate: RequestGate

    /// Creates a client for a service and application.
    ///
    /// - Parameters:
    ///   - configuration: The service URL, caller identity, and rate-limit preferences.
    ///   - transport: The HTTP transport to use. The default uses Foundation's shared URL session.
    public init(configuration: ClientConfiguration, transport: any HTTPTransport = URLSessionTransport()) {
        self.init(configuration: configuration, transport: transport, timing: .live)
    }

    init(configuration: ClientConfiguration, transport: any HTTPTransport, timing: RequestTiming) {
        self.configuration = configuration
        self.gate = RequestGate(transport: transport, configuration: configuration, timing: timing)
    }

    /// Finds the best matching lyrics for a track.
    ///
    /// Supply the album and duration when available to improve matching. LRCLIB matches a
    /// supplied duration within approximately two seconds.
    ///
    /// - Parameter track: The title, artist, and optional album and duration to match.
    /// - Returns: The matching record, with any available lyric formats parsed.
    /// - Throws: ``LRCLIBError`` for an API failure, including HTTP 404 when no match exists;
    ///   ``LRCParseError`` or ``LyricsFileError`` for malformed lyrics; a transport error;
    ///   or `CancellationError` when the task is cancelled.
    public func lyrics(for track: TrackQuery) async throws -> LyricsRecord {
        var items = [
            URLQueryItem(name: "track_name", value: track.title),
            URLQueryItem(name: "artist_name", value: track.artist),
        ]
        if let album = track.album { items.append(.init(name: "album_name", value: album)) }
        if let duration = track.duration { items.append(.init(name: "duration", value: String(seconds(duration)))) }
        let data = try await gate.send(request(path: "get", query: items))
        return try await Self.decode(LyricsRecord.self, from: data)
    }

    /// Fetches a lyric record by its LRCLIB identifier.
    ///
    /// - Parameter id: An identifier obtained from an earlier lookup or search.
    /// - Returns: The record associated with the identifier.
    /// - Throws: ``LRCLIBError`` for an API failure, including HTTP 404 for a missing record;
    ///   a lyric parsing error, a transport error, or `CancellationError`.
    public func lyrics(id: TrackID) async throws -> LyricsRecord {
        let data = try await gate.send(request(path: "get/\(id.value)"))
        return try await Self.decode(LyricsRecord.self, from: data)
    }

    /// Searches for records using a keyword or track-specific filters.
    ///
    /// - Parameter search: The search criteria, created with ``LyricsSearch``.
    /// - Returns: Up to 20 matching records, or an empty array if there are no matches.
    ///   The service currently does not offer pagination.
    /// - Throws: ``LRCLIBError``, a lyric parsing error, a transport error, or `CancellationError`.
    public func search(_ search: LyricsSearch) async throws -> [LyricsRecord] {
        var items: [URLQueryItem]
        switch search.mode {
        case .keyword(let text): items = [.init(name: "q", value: text)]
        case .track(let title, let artist, let album):
            items = [.init(name: "track_name", value: title)]
            if let artist { items.append(.init(name: "artist_name", value: artist)) }
            if let album { items.append(.init(name: "album_name", value: album)) }
        }
        let data = try await gate.send(request(path: "search", query: items))
        return try await Self.decode([LyricsRecord].self, from: data)
    }

    /// Requests a fresh authorization challenge for publishing or flagging lyrics.
    ///
    /// Use this method when you need to prepare a token separately. The convenience
    /// `publish(_:)` and `flag(_:)` methods perform this step for you.
    ///
    /// - Returns: A challenge that must be solved and used within its five-minute lifetime.
    /// - Throws: ``LRCLIBError``, a transport error, or `CancellationError`.
    public func requestChallenge() async throws -> PublishChallenge {
        let data = try await gate.send(request(path: "request-challenge", method: "POST"))
        let challenge = try await Self.decode(ChallengeResponse.self, from: data)
        return try PublishChallenge(
            prefix: challenge.prefix, target: challenge.target,
            deadline: ContinuousClock.now.advanced(by: .seconds(300)))
    }

    /// Publishes lyrics after obtaining a fresh authorization token.
    ///
    /// Submitting a track that already exists creates a new lyrics revision on LRCLIB.
    /// Previous revisions remain with the service.
    ///
    /// - Parameter submission: The track metadata and lyrics to publish.
    /// - Throws: ``LRCLIBError``, a transport error, or `CancellationError`.
    ///
    /// A failed write is not retried automatically. Check the result before submitting again.
    public func publish(_ submission: PublishRequest) async throws {
        let challenge = try await requestChallenge()
        let token = try await challenge.solve()
        try await publish(submission, using: token)
    }

    /// Publishes lyrics using a token you have already prepared.
    ///
    /// - Parameters:
    ///   - submission: The track metadata and lyrics to publish.
    ///   - token: A fresh token returned by ``PublishChallenge/solve()``. A token can authorize one write.
    /// - Throws: ``LRCLIBError`` if the token is expired, already used, or rejected by the service;
    ///   a transport error; or `CancellationError`.
    ///
    /// After an attempted submission, obtain a fresh token before trying again.
    public func publish(_ submission: PublishRequest, using token: PublishToken) async throws {
        var request = try request(path: "publish", method: "POST")
        request.httpBody = try JSONEncoder().encode(PublishBody(submission))
        _ = try await gate.send(request, token: token)
    }

    /// Reports a record's currently published lyrics after obtaining a fresh token.
    ///
    /// - Parameter flag: The record identifier and optional explanation for the report.
    /// - Throws: ``LRCLIBError``, a transport error, or `CancellationError`.
    public func flag(_ flag: FlagRequest) async throws {
        let challenge = try await requestChallenge()
        let token = try await challenge.solve()
        try await self.flag(flag, using: token)
    }

    /// Reports a record's currently published lyrics using a prepared token.
    ///
    /// - Parameters:
    ///   - flag: The record identifier and optional explanation for the report.
    ///   - token: A fresh token returned by ``PublishChallenge/solve()``.
    /// - Throws: ``LRCLIBError`` if the token is expired, already used, or rejected by the service;
    ///   a transport error; or `CancellationError`.
    public func flag(_ flag: FlagRequest, using token: PublishToken) async throws {
        var request = try request(path: "flag", method: "POST")
        request.httpBody = try JSONEncoder().encode(FlagBody(trackId: flag.trackID.value, content: flag.reason))
        _ = try await gate.send(request, token: token)
    }

    private func request(path: String, method: String = "GET", query: [URLQueryItem] = []) throws -> URLRequest {
        let url = configuration.baseURL.appending(path: path)
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            throw LRCLIBError.invalidResponse
        }
        if !query.isEmpty {
            components.queryItems = query
            // URLComponents permits '+', but many query decoders interpret it as a space.
            components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        }
        guard let url = components.url else { throw LRCLIBError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(configuration.identity.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if method == "POST" { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        return request
    }

    @concurrent
    private static func decode<Value: Decodable & Sendable>(_ type: Value.Type, from data: Data) async throws -> Value {
        try Task.checkCancellation()
        let value: Value
        do { value = try JSONDecoder().decode(type, from: data) } catch let error as DecodingError {
            throw LRCLIBError.decoding(String(describing: error))
        }
        try Task.checkCancellation()
        return value
    }
}
