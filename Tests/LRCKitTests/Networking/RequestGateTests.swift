import Foundation
import Testing

@testable import LRCKit

@Suite(.timeLimit(.minutes(1)))
struct RequestGateTests {
    @Test func concurrentCallersAreSerializedAndSpaced() async throws {
        let clock = TestClock()
        let transport = MockTransport { _, _ in
            await Task.yield()
            return HTTPResponse(statusCode: 200, body: sampleRecord)
        }
        let client = LRCLIBClient(configuration: try testConfiguration(), transport: transport, timing: clock.timing)
        try await withThrowingTaskGroup(of: LyricsRecord.self) { group in
            for id in 1...20 {
                group.addTask { try await client.lyrics(id: TrackID(id)) }
            }
            for try await record in group { #expect(record.id.value == 42) }
        }
        #expect(await transport.maximumActive == 1)
        #expect(await transport.requests.count == 20)
        #expect(clock.sleeps == Array(repeating: .milliseconds(250), count: 19))
    }

    @Test func retryAfterIsHonoredBeforeRetryingGET() async throws {
        let clock = TestClock()
        let transport = MockTransport { _, index in
            index == 0
                ? HTTPResponse(statusCode: 429, headers: ["rEtRy-AfTeR": "3"])
                : HTTPResponse(statusCode: 200, body: sampleRecord)
        }
        let client = LRCLIBClient(configuration: try testConfiguration(), transport: transport, timing: clock.timing)
        _ = try await client.lyrics(id: TrackID(42))
        #expect(clock.sleeps == [.seconds(3)])
        #expect(await transport.requests.count == 2)
    }

    @Test func exhaustedRetriesKeepCooldownForFollowingCalls() async throws {
        let clock = TestClock()
        let transport = MockTransport { _, index in
            index < 2
                ? HTTPResponse(statusCode: 429, headers: ["Retry-After": "2"])
                : HTTPResponse(statusCode: 200, body: sampleRecord)
        }
        let client = LRCLIBClient(
            configuration: try testConfiguration(retries: 1), transport: transport, timing: clock.timing)
        await #expect(throws: LRCLIBError.http(statusCode: 429, problem: nil, retryAfter: .seconds(2))) {
            try await client.lyrics(id: TrackID(42))
        }
        _ = try await client.lyrics(id: TrackID(42))
        #expect(clock.sleeps == [.seconds(2), .seconds(2)])
    }

    @Test func cancellingQueuedRequestRemovesItWithoutSending() async throws {
        let started = TestSignal()
        let release = TestSignal()
        let transport = MockTransport { _, index in
            if index == 0 {
                await started.signal()
                await release.wait()
            }
            return HTTPResponse(statusCode: 200)
        }
        let gate = RequestGate(transport: transport, configuration: try testConfiguration(), timing: TestClock().timing)
        let request = URLRequest(url: try #require(URL(string: "https://example.com")))
        let first = Task { try await gate.send(request) }
        await started.wait()
        let second = Task { try await gate.send(request) }
        while await gate.waiters.isEmpty { await Task.yield() }
        second.cancel()
        await #expect(throws: CancellationError.self) { try await second.value }
        #expect(await gate.waiters.isEmpty)
        await release.signal()
        _ = try await first.value
        _ = try await gate.send(request)
        #expect(await transport.requests.count == 2)
    }

    @Test func cancellationDuringCooldownReleasesPermit() async throws {
        let enteredSleep = TestSignal()
        let start = ContinuousClock.now
        let timing = RequestTiming(
            now: { start },
            sleep: { _ in
                await enteredSleep.signal()
                // A cancellable suspended clock stands in for an unfinished server cooldown.
                try await Task.sleep(for: .seconds(3600))
            })
        let transport = MockTransport { _, _ in HTTPResponse(statusCode: 200) }
        let gate = RequestGate(transport: transport, configuration: try testConfiguration(), timing: timing)
        let request = URLRequest(url: try #require(URL(string: "https://example.com")))
        _ = try await gate.send(request)
        let waiting = Task { try await gate.send(request) }
        await enteredSleep.wait()
        waiting.cancel()
        await #expect(throws: CancellationError.self) { try await waiting.value }
        #expect(await transport.requests.count == 1)
        #expect(await gate.waiters.isEmpty)
    }

    @Test func activeRequestCancellationPropagatesAndQueueRecovers() async throws {
        let started = TestSignal()
        let transport = MockTransport { _, index in
            if index == 0 {
                await started.signal()
                try await Task.sleep(for: .seconds(3600))
            }
            return HTTPResponse(statusCode: 200, body: sampleRecord)
        }
        let client = LRCLIBClient(
            configuration: try testConfiguration(), transport: transport, timing: TestClock().timing)
        let task = Task { try await client.lyrics(id: TrackID(42)) }
        await started.wait()
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        _ = try await client.lyrics(id: TrackID(42))
        #expect(await transport.requests.count == 2)
    }

    @Test func parsesDeltaAndHTTPDateRetryHeaders() {
        #expect(RequestGate.retryDelay("12") == .seconds(12))
        #expect(RequestGate.retryDelay("-1") == nil)
        #expect(RequestGate.retryDelay("nan") == nil)
        #expect(
            RequestGate.retryDelay("Thu, 01 Jan 1970 00:00:10 GMT", now: Date(timeIntervalSince1970: 0)) == .seconds(10)
        )
    }
}
