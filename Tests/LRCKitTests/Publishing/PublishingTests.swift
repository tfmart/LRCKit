import Foundation
import Testing

@testable import LRCKit

@Suite(.timeLimit(.minutes(1)))
struct PublishingTests {
    @Test func proofOfWorkMatchesKnownVectorAndAcceptsEquality() async throws {
        let challenge = try PublishChallenge(
            prefix: "LRCKit", target: "00bda3ac89ef3124dce173c41d36696465bd2e4008980f2e3a31e603499a597f",
            deadline: .now.advanced(by: .seconds(300)))
        let token = try await challenge.solve()
        #expect(try await token.consume() == "LRCKit:104")
        await #expect(throws: LRCLIBError.tokenAlreadyUsed) { try await token.consume() }
        await #expect(throws: LRCLIBError.challengeAlreadySolved) { try await challenge.solve() }
    }

    @Test func publishAutomaticallySolvesAndSendsTypedPayload() async throws {
        let transport = MockTransport { _, index in
            if index == 0 {
                return HTTPResponse(
                    statusCode: 200,
                    body: Data("{\"prefix\":\"test\",\"target\":\"\(String(repeating: "f", count: 64))\"}".utf8))
            }
            return HTTPResponse(statusCode: 201)
        }
        let client = LRCLIBClient(
            configuration: try testConfiguration(), transport: transport, timing: TestClock().timing)
        let track = try TrackMetadata(title: "Track", artist: "Artist", album: "", duration: .seconds(123))
        let synced = try SyncedLyrics(lrc: "[00:01.00]Synthetic lyric")
        try await client.publish(
            PublishRequest(track: track, lyrics: .synced(synced, plain: PlainLyrics("Synthetic lyric"))))
        let requests = await transport.requests
        #expect(requests.count == 2)
        #expect(requests[0].url?.path == "/api/request-challenge")
        #expect(requests[0].httpMethod == "POST")
        #expect(requests[1].url?.path == "/api/publish")
        #expect(requests[1].httpMethod == "POST")
        #expect(requests[1].value(forHTTPHeaderField: "X-Publish-Token") == "test:0")
        let data = try #require(requests[1].httpBody)
        let body = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(body["trackName"] as? String == "Track")
        #expect(body["duration"] as? Int == 123)
        #expect(body["syncedLyrics"] as? String == synced.lrc)
        #expect(body["lyricsfile"] == nil)
    }

    @Test func lyricsfileAndInstrumentalPayloadsAreUnambiguous() throws {
        let track = try TrackMetadata(title: "Track", artist: "Artist", album: "Album", duration: .seconds(123))
        let file = try LyricsFile(yaml: sampleYAML)
        let body = PublishBody(try PublishRequest(track: track, lyrics: .lyricsFile(file)))
        #expect(body.lyricsfile == sampleYAML)
        #expect(body.plainLyrics == nil)
        #expect(body.syncedLyrics == nil)
        let instrumental = PublishBody(try PublishRequest(track: track, lyrics: .instrumental))
        #expect(instrumental.plainLyrics == "")
        #expect(instrumental.syncedLyrics == "")
        #expect(throws: ValidationError.self) { try PublishRequest(track: track, lyrics: .plain(PlainLyrics(""))) }
    }

    @Test func writesAreNotRetriedAndCooldownAppliesToNextRequest() async throws {
        let clock = TestClock()
        let transport = MockTransport { _, index in
            index == 0
                ? HTTPResponse(statusCode: 429, headers: ["Retry-After": "7"])
                : HTTPResponse(statusCode: 200, body: sampleRecord)
        }
        let client = LRCLIBClient(configuration: try testConfiguration(), transport: transport, timing: clock.timing)
        let token = PublishToken(value: "test:0", deadline: .now.advanced(by: .seconds(300)))
        await #expect(throws: LRCLIBError.http(statusCode: 429, problem: nil, retryAfter: .seconds(7))) {
            try await client.flag(FlagRequest(trackID: TrackID(42), reason: "Wrong track"), using: token)
        }
        #expect(await transport.requests.count == 1)
        _ = try await client.lyrics(id: TrackID(42))
        #expect(clock.sleeps == [.seconds(7)])
        let request = try #require(await transport.requests.first)
        #expect(request.url?.path == "/api/flag")
        let data = try #require(request.httpBody)
        let body = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(body["trackId"] as? Int == 42)
        #expect(body["content"] as? String == "Wrong track")
    }

    @Test func expiredAndInvalidChallengesFail() async throws {
        let expired = try PublishChallenge(
            prefix: "test", target: String(repeating: "f", count: 64), deadline: .now.advanced(by: .seconds(-1)))
        await #expect(throws: LRCLIBError.challengeExpired) { try await expired.solve() }
        let token = PublishToken(value: "test:0", deadline: .now.advanced(by: .seconds(-1)))
        await #expect(throws: LRCLIBError.challengeExpired) { try await token.consume() }
        for target in ["not hex", String(repeating: "é", count: 32), String(repeating: "g", count: 64)] {
            #expect(throws: LRCLIBError.invalidChallenge) {
                try PublishChallenge(prefix: "test", target: target, deadline: .now.advanced(by: .seconds(300)))
            }
        }
    }

    @Test func proofOfWorkHonorsTaskCancellation() async throws {
        let challenge = try PublishChallenge(
            prefix: "cancel", target: String(repeating: "0", count: 64),
            deadline: .now.advanced(by: .seconds(300)))
        let operation = Task { try await challenge.solve() }
        // Actor observation synchronizes with entry into solve(), without a timing-based sleep.
        while !(await challenge.started) { await Task.yield() }
        operation.cancel()
        await #expect(throws: CancellationError.self) { try await operation.value }
    }
}
