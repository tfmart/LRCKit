import Foundation
import Testing

@testable import LRCKit

struct ClientTests {
    @MainActor
    @Test func lyricsfileWordTimingCrossesTheMainActorBoundary() async throws {
        var payload = try #require(JSONSerialization.jsonObject(with: sampleRecord) as? [String: Any])
        payload["lyricsfile"] = sampleYAML
        let data = try JSONSerialization.data(withJSONObject: payload)
        let transport = MockTransport { _, _ in HTTPResponse(statusCode: 200, body: data) }
        let client = LRCLIBClient(configuration: try testConfiguration(), transport: transport)
        let record = try await client.lyrics(id: TrackID(42))
        #expect(record.lyricsFile?.lines.first?.words.first?.start == .milliseconds(1200))
        #expect(record.lyricsFile?.metadata.duration == .milliseconds(123456))
    }

    @Test func metadataLookupEncodesQueryAndDecodesTypedLyrics() async throws {
        let transport = MockTransport { _, _ in HTTPResponse(statusCode: 200, body: sampleRecord) }
        let client = LRCLIBClient(
            configuration: try testConfiguration(), transport: transport, timing: TestClock().timing)
        let record = try await client.lyrics(
            for: TrackQuery(title: "A+B & C?", artist: "Björk / Artist", duration: .milliseconds(123456)))
        #expect(try record.id == TrackID(42))
        #expect(record.syncedLyrics?.lines.first?.timestamp == .milliseconds(1234))
        #expect(record.duration == .seconds(123.456))
        let request = try #require(await transport.requests.first)
        let url = try #require(request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(components.path == "/api/get")
        #expect(query["track_name"] == "A+B & C?")
        #expect(query["artist_name"] == "Björk / Artist")
        #expect(query["duration"] == "123.456")
        #expect(query["album_name"] == nil)
        #expect(url.absoluteString.contains("%2B"))
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "LRCKit Tests v1.0 (https://example.com)")
        #expect(request.httpMethod == "GET")
    }

    @Test func searchModesAndIDLookup() async throws {
        let transport = MockTransport { request, _ in
            HTTPResponse(
                statusCode: 200, body: request.url?.lastPathComponent == "search" ? Data("[]".utf8) : sampleRecord)
        }
        let client = LRCLIBClient(
            configuration: try testConfiguration(), transport: transport, timing: TestClock().timing)
        #expect(try await client.search(.keyword("all fields")).isEmpty)
        #expect(try await client.search(.track(title: "Song", artist: "Artist", album: "Album")).isEmpty)
        _ = try await client.lyrics(id: TrackID(42))
        let requests = await transport.requests
        #expect(requests[0].url?.query == "q=all%20fields")
        #expect(requests[1].url?.query?.contains("track_name=Song") == true)
        #expect(requests[1].url?.query?.contains("q=") == false)
        #expect(requests[2].url?.path == "/api/get/42")
    }

    @Test func serverProblemsRemainTyped() async throws {
        let transport = MockTransport { _, _ in
            HTTPResponse(statusCode: 404, body: Data(#"{"code":404,"name":"TrackNotFound","message":"Missing"}"#.utf8))
        }
        let client = LRCLIBClient(configuration: try testConfiguration(), transport: transport)
        do {
            _ = try await client.lyrics(id: TrackID(1))
            Issue.record("Expected a missing-track error")
        } catch LRCLIBError.http(let status, let problem, let retryAfter) {
            #expect(status == 404)
            #expect(problem?.name == "TrackNotFound")
            #expect(problem?.message == "Missing")
            #expect(retryAfter == nil)
        }
    }

    @Test func invalidRequestsFailBeforeNetworking() throws {
        #expect(throws: ValidationError.self) { try TrackQuery(title: " ", artist: "Artist") }
        #expect(throws: ValidationError.self) { try TrackQuery(title: "Title", artist: "Artist", duration: .zero) }
        #expect(throws: ValidationError.self) {
            try TrackQuery(title: "Title", artist: "Artist", duration: .seconds(3601))
        }
        #expect(throws: ValidationError.self) { try TrackID(-1) }
        #expect(throws: ValidationError.self) { try LyricsSearch.keyword("") }
        #expect(throws: ValidationError.self) {
            try ClientIdentity(name: "A\r\nInjected: header", version: "1", contact: "https://example.com")
        }
        #expect(throws: ValidationError.self) { try JSONDecoder().decode(TrackID.self, from: Data("0".utf8)) }
    }

    @Test func malformedNetworkPayloadsFailExplicitly() async throws {
        let transport = MockTransport { _, _ in HTTPResponse(statusCode: 200, body: Data("not JSON".utf8)) }
        let client = LRCLIBClient(configuration: try testConfiguration(), transport: transport)
        await #expect(throws: LRCLIBError.self) { try await client.lyrics(id: TrackID(42)) }
        let badLRC = Data(
            String(decoding: sampleRecord, as: UTF8.self).replacingOccurrences(of: "[00:01.234]", with: "[00:99]").utf8)
        #expect(throws: LRCParseError.self) { try JSONDecoder().decode(LyricsRecord.self, from: badLRC) }
    }
}
