import Foundation

@testable import LRCKit

func testConfiguration(retries: Int = 2) throws -> ClientConfiguration {
    try ClientConfiguration(
        identity: ClientIdentity(name: "LRCKit Tests", version: "1.0", contact: "https://example.com"),
        maximumRateLimitRetries: retries)
}

let sampleRecord = Data(
    #"{"id":42,"trackName":"Test Song","artistName":"Test Artist","albumName":"Test Album","duration":123.456,"instrumental":false,"plainLyrics":"Hello\nAgain","syncedLyrics":"[00:01.234]Hello\n[00:03.00]Again"}"#
        .utf8)

let sampleYAML = """
    version: '1.0'
    metadata:
      title: Test Song
      artist: Test Artist
      duration_ms: 123456
      offset_ms: -100
      language: en
    lines:
      - text: Hello world
        start_ms: 1200
        end_ms: 2800
        words:
          - text: 'Hello '
            start_ms: 1200
            end_ms: 1900
          - text: world
            start_ms: 1900
      - text: Overlap
        start_ms: 2000
        end_ms: 3000
    plain: |
      [Verse]
      Hello world
      Overlap
    """
