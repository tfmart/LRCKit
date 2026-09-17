# ``LRCKit``

Get started with asynchronous lyric lookup and typed playback cues.

## Overview

### Quickstart

Create a client with your app's name, version, and contact URL, then look up a recording.
Reuse the client across requests. LRCLIB does not require an API key.

```swift
import LRCKit

let identity = try ClientIdentity(
    name: "My Music App",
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

print(record.plainLyrics?.text ?? "No plain lyrics available")
if let lyrics = record.syncedLyrics {
    let currentLines = lyrics.lines(at: .milliseconds(17_120))
    for line in currentLines {
        print(line.text)
    }
}
```

Title and artist are required; album and duration are optional. A supplied duration
must be between 1 and 3600 seconds. All lyric positions use Swift's `Duration`.

For multiple candidates, use `try await client.search(.keyword("track artist"))`.
To retrieve a saved record, pass its ``LyricsRecord/id`` to `client.lyrics(id:)`.
A lookup with no match throws ``LRCLIBError`` with HTTP status 404; search returns
an empty array. Lyric formats are optional, so check each property before displaying it.

## Topics

### Framework integration

- <doc:UsingMusicKitAndShazamKit>
