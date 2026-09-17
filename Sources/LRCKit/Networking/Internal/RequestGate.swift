import Foundation

/// An explicit permit is necessary: actor isolation alone does not serialize async I/O.
actor RequestGate {
    private let transport: any HTTPTransport
    private let configuration: ClientConfiguration
    private let timing: RequestTiming
    private var occupied = false
    private(set) var waiters: [RequestWaiter] = []
    private var nextRequest: ContinuousClock.Instant?

    init(transport: any HTTPTransport, configuration: ClientConfiguration, timing: RequestTiming) {
        self.transport = transport
        self.configuration = configuration
        self.timing = timing
    }

    func send(_ request: URLRequest, token: PublishToken? = nil) async throws -> Data {
        try await acquire()
        defer { release() }
        var attempt = 0
        while true {
            try Task.checkCancellation()
            if let deadline = nextRequest, deadline > timing.now() {
                try await timing.sleep(deadline)
            }
            try Task.checkCancellation()
            var authorizedRequest = request
            if let token {
                authorizedRequest.setValue(try await token.consume(), forHTTPHeaderField: "X-Publish-Token")
            }
            let response: HTTPResponse
            do {
                try Task.checkCancellation()
                response = try await transport.send(authorizedRequest)
            } catch {
                nextRequest = timing.now().advanced(by: configuration.requestSpacing)
                if Task.isCancelled || (error as? URLError)?.code == .cancelled { throw CancellationError() }
                throw error
            }
            nextRequest = timing.now().advanced(by: configuration.requestSpacing)
            let retryAfter: Duration?
            if response.statusCode == 429 {
                retryAfter = Self.retryDelay(response.header("Retry-After")) ?? .seconds(60)
                if let retryAfter {
                    nextRequest = timing.now().advanced(by: max(retryAfter, configuration.requestSpacing))
                }
            } else {
                retryAfter = nil
            }
            try Task.checkCancellation()
            if (200..<300).contains(response.statusCode) { return response.body }
            if response.statusCode == 429, request.httpMethod == "GET",
                attempt < configuration.maximumRateLimitRetries
            {
                attempt += 1
                continue
            }
            let problem = try? JSONDecoder().decode(APIProblem.self, from: response.body)
            throw LRCLIBError.http(statusCode: response.statusCode, problem: problem, retryAfter: retryAfter)
        }
    }

    static func retryDelay(_ header: String?, now: Date = Date()) -> Duration? {
        guard let header else { return nil }
        let value = header.trimmingCharacters(in: .whitespacesAndNewlines)
        if let seconds = Double(value), seconds.isFinite, seconds >= 0, seconds < Double(Int64.max / 2) {
            return .seconds(seconds)
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
        guard let date = formatter.date(from: value) else { return nil }
        return .seconds(max(0, date.timeIntervalSince(now)))
    }

    private func acquire() async throws {
        try Task.checkCancellation()
        if !occupied {
            occupied = true
            return
        }
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                } else {
                    waiters.append(RequestWaiter(id: id, continuation: continuation))
                }
            }
        } onCancel: {
            // Only bridges the synchronous cancellation hook to actor-isolated queue cleanup.
            Task { await self.cancelWaiter(id) }
        }
        // The caller owns the permit now, even if cancellation raced with the handoff.
        // send() installs its defer before checking cancellation again.
    }

    private func cancelWaiter(_ id: UUID) {
        guard let index = waiters.firstIndex(where: { $0.id == id }) else { return }
        waiters.remove(at: index).continuation.resume(throwing: CancellationError())
    }

    private func release() {
        if waiters.isEmpty { occupied = false } else { waiters.removeFirst().continuation.resume() }
    }
}
