# LRCKit

A Swift client for the [LRCLIB API](https://lrclib.net/docs): fetch, search, publish, and flag lyrics with async/await and typed, time-synced results.

## Requirements

- Swift 6.4
- iOS 16+, macOS 13+, tvOS 16+, watchOS 9+, visionOS 1+

## Installation

Add LRCKit with Swift Package Manager:

```swift
dependencies: [
    .package(url: "https://github.com/tfmart/LRCKit.git", from: "1.0.0")
]
```

Then add `"LRCKit"` to your target's dependencies.

## Usage

### Create a client

```swift
import LRCKit

let identity = try ClientIdentity(name: "My App", version: "1.0", contact: "https://example.com")
let client = LRCLIBClient(configuration: try ClientConfiguration(identity: identity))
```

Use a single client for the whole app. It queues requests and handles LRCLIB's rate limits for you.

### Fetch and search

```swift
// Best match (title and artist are required)
let record = try await client.lyrics(for: TrackQuery(
    title: "Track title",
    artist: "Artist name",
    album: "Album name",
    duration: .seconds(233)
))

// By ID
let byID = try await client.lyrics(id: TrackID(3396226))

// Search (up to 20 results)
let matches = try await client.search(.keyword("track artist"))
let filtered = try await client.search(.track(title: "Track", artist: "Artist"))
```

### Read lyrics

```swift
if let lyrics = record.syncedLyrics {
    for line in lyrics.lines {
        print(line.timestamp, line.text)
    }
    let current = lyrics.lines(at: .milliseconds(17_120))
}

if let file = record.lyricsFile {          // word-level timing
    for line in file.lines {
        for word in line.words {
            print(word.start, word.end, word.text)
        }
    }
}

let text = record.plainLyrics?.text
```

All times are Swift `Duration` values measured from the start of the track. Timestamps aren't shifted: if you want `SyncedLyrics.offset` applied, apply it in your player.

### Publish and flag

```swift
let line = try SyncedLyrics.Line(timestamp: .milliseconds(1_250), text: "Example lyric")
let metadata = try TrackMetadata(title: "Track", artist: "Artist", album: "Album", duration: .seconds(233))

try await client.publish(PublishRequest(track: metadata, lyrics: .synced(SyncedLyrics(lines: [line]))))
try await client.flag(FlagRequest(trackID: record.id, reason: "Incorrect lyrics"))
```

Lyrics can be `.plain`, `.synced`, `.lyricsFile`, or `.instrumental`. LRCKit solves LRCLIB's proof-of-work challenge for you. Writes are never retried automatically.

### Errors

```swift
do {
    let record = try await client.lyrics(id: TrackID(42))
} catch LRCLIBError.http(let status, let problem, let retryAfter) {
    print(status, problem?.message, retryAfter)
}
```

Invalid input throws a validation error before any request is sent. Malformed lyrics throw `LRCParseError` or `LyricsFileError`. Network failures such as `URLError` are passed through unchanged.

## Documentation

You can build the full API reference with DocC (**Product → Build Documentation** in Xcode). It includes a [quickstart](Sources/LRCKit/LRCKit.docc/LRCKit.md) and a guide to [using LRCKit with MusicKit and ShazamKit](Sources/LRCKit/LRCKit.docc/UsingMusicKitAndShazamKit.md).

## Contributing

Issues and pull requests are welcome. Before you open a PR, make sure the tests pass:

```sh
swift test
xcodebuild -scheme LRCKit -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

- Compiler warnings are errors, so the build must be warning-free.
- Tests use injected transports and clocks and never call the live API. Keep it that way: test new behavior with a mock `HTTPTransport`.
- If you change public API, update the DocC docs too.

## License

LRCKit is available under the MIT license. See [LICENSE](LICENSE).
