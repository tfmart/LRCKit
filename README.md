# LRCKit

A Swift package for the [LRCLIB API](https://lrclib.net/docs), with async/await networking, Sendable models, and typed lyrics.

Requires Swift 6.4. Supports iOS 16+, macOS 13+, tvOS 16+, watchOS 9+, and visionOS 1+. Uses Foundation for networking, CryptoKit for publishing challenges, and [Yams](https://github.com/jpsim/Yams) for Lyricsfile YAML.

## Usage

Add this directory as a local Swift package in Xcode, then import `LRCKit`.

```swift
import LRCKit

let identity = try ClientIdentity(
    name: "My App",
    version: "1.0",
    contact: "https://example.com"
)
let client = LRCLIBClient(
    configuration: try ClientConfiguration(identity: identity)
)

let record = try await client.lyrics(for: TrackQuery(
    title: "Track title",
    artist: "Artist name",
    album: "Album name",
    duration: .seconds(233)
))

let matches = try await client.search(.keyword("track artist"))
let filtered = try await client.search(.track(title: "Track", artist: "Artist"))
let byID = try await client.lyrics(id: TrackID(3396226))
```

The best-match query requires title and artist. Album and duration are optional; a supplied duration must be between 1 and 3600 seconds. Search requires either a keyword or a track title, and the two modes cannot be combined. LRCLIB currently limits search to 20 results without pagination.

## Timing and lyrics

Every public track duration, lyric position, end time, and offset uses Swift's built-in `Duration`. A lyric position is elapsed time from the start of the audio. `Date` is used only for HTTP wall-clock dates; `ContinuousClock` controls scheduling and challenge expiry.

```swift
if let lyrics = record.syncedLyrics {
    for line in lyrics.lines {
        let position: Duration = line.timestamp
        print(position, line.text)
    }

    let currentLines = lyrics.lines(at: .milliseconds(17_120))
    let offset: Duration = lyrics.offset
}

if let file = record.lyricsFile {
    for line in file.lines {
        let start: Duration = line.start
        let end: Duration? = line.end
        for word in line.words {
            print(word.start, word.end, word.text)
        }
    }
}
```

- `PlainLyrics` preserves text, whitespace, and line breaks.
- `SyncedLyrics` parses line-synchronized LRC, including repeated timestamps, metadata, BOM/CRLF input, and blank cues. Its lines are sorted stably. Original LRC remains available through `lrc` for lossless publishing. Inline enhanced-LRC word tags are retained as text; word synchronization is modeled through Lyricsfile.
- `LyricsFile` supports the [1.0 draft](https://github.com/tranxuanthang/lyricsfile/blob/main/SPECIFICATION.md), including word timing, overlaps, and optional end times. Original YAML and unknown fields are preserved in `yaml`. Unknown versions, duplicate keys, custom tags, anchors/aliases, and invalid timing are rejected. YAML input is limited to 2 MB and the parsed structure to 32 levels of nesting.
- Parsing malformed lyrics throws `LRCParseError` or `LyricsFileError`; records are not silently returned with missing lyric content. `lyricsFile` is optional to accommodate older server responses.
- Timestamps remain unshifted. `SyncedLyrics.offset` is exposed for the player to apply; Lyricsfile offset semantics are still unresolved in the draft. No end times are inferred, and overlapping lines remain independent.

Use `.milliseconds(...)` when constructing lyric positions: LRC and Lyricsfile have millisecond precision, and constructors reject negative or sub-millisecond positions. Fractional `.seconds(Double)` values can carry floating-point rounding, so integral milliseconds are preferred.

```swift
let line = try SyncedLyrics.Line(timestamp: .milliseconds(1_250), text: "Example lyric")
let synced = try SyncedLyrics(lines: [line])

let word = try LyricWord(text: "Example", start: .milliseconds(1_250), end: .milliseconds(1_900))
let timedLine = try LyricLine(text: "Example", start: word.start, end: word.end, words: [word])
let file = try LyricsFile(
    metadata: LyricsFile.Metadata(title: "Track", artist: "Artist"),
    lines: [timedLine]
)
```

## Publishing and flagging

```swift
let metadata = try TrackMetadata(
    title: "Track", artist: "Artist", album: "Album", duration: .seconds(233)
)
let submission = try PublishRequest(track: metadata, lyrics: .synced(synced))
try await client.publish(submission)

try await client.flag(FlagRequest(trackID: record.id, reason: "Incorrect lyrics"))
```

Submissions explicitly choose `.instrumental`, `.plain`, `.synced`, or `.lyricsFile`. Empty plain or synchronized submissions are rejected, preventing an accidental instrumental submission. Selecting Lyricsfile omits both legacy lyric fields from the request.

These methods request a fresh challenge, solve it using SHA-256 on the concurrent executor, and send the result with a single-use token. The lower-level flow is also available:

```swift
let challenge = try await client.requestChallenge()
let token = try await challenge.solve()
try await client.publish(submission, using: token)
```

Challenges expire after five minutes. Tokens and challenges are actors, so simultaneous callers cannot consume the same token or solve the same challenge twice. After a failed submission, request a fresh challenge. Writes are never automatically retried.

## Concurrency, rate limits, and errors

Reuse one `LRCLIBClient` per server. Copies share an actor-protected FIFO request queue. The queue permits only one network request at a time, including across suspension points, and waits 250 ms between requests by default. Creating independent clients creates independent queues.

A `429` response updates the shared cooldown from `Retry-After` (seconds or an HTTP date). GET requests retry at most twice by default. The cooldown is retained after exhausted retries, failed writes, and cancellation. A missing or invalid retry header uses a 60-second fallback. Spacing and GET retry count can be configured.

Cancellation stops pending network requests, rate-limit waits, and challenge solving. The client can be used from any actor, including `MainActor`.

```swift
do {
    let record = try await client.lyrics(id: TrackID(42))
    print(record.title)
} catch is CancellationError {
    // The caller cancelled the operation.
} catch LRCLIBError.http(let status, let problem, let retryAfter) {
    print(status, problem?.message, retryAfter)
}
```

HTTP failures use `LRCLIBError.http`, including status, the optional typed server problem, and retry duration. Transport errors such as `URLError` remain available to callers. Local validation errors and lyric parsing errors retain their own types. Inject any `HTTPTransport` or a `URLSessionTransport(session:)` for testing or custom session configuration.

## Documentation and verification

DocC includes the public API reference, a [quickstart](Sources/LRCKit/LRCKit.docc/LRCKit.md), and a short [MusicKit and ShazamKit guide](Sources/LRCKit/LRCKit.docc/UsingMusicKitAndShazamKit.md). In Xcode, use **Product → Build Documentation** for the package, or run `xcodebuild -scheme LRCKit -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO docbuild`.

```sh
swift test -Xswiftc -warnings-as-errors
xcodebuild -scheme LRCKit -destination 'generic/platform=iOS' \
    CODE_SIGNING_ALLOWED=NO build
```

The library and test targets treat all compiler warnings as errors through the package manifest. The tests use injected transports and clocks. They exercise wire encoding, typed decoding, timing precision, malformed lyrics, serialized requests, cancellation, cooldowns, and publishing-token behavior without making live API calls.
