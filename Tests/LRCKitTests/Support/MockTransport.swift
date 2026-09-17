import Foundation

@testable import LRCKit

actor MockTransport: HTTPTransport {
    private(set) var requests: [URLRequest] = []
    private(set) var maximumActive = 0
    private var active = 0
    private let handler: @Sendable (URLRequest, Int) async throws -> HTTPResponse

    init(_ handler: @escaping @Sendable (URLRequest, Int) async throws -> HTTPResponse) {
        self.handler = handler
    }

    func send(_ request: URLRequest) async throws -> HTTPResponse {
        requests.append(request)
        let index = requests.count - 1
        active += 1
        maximumActive = max(maximumActive, active)
        defer { active -= 1 }
        return try await handler(request, index)
    }
}
