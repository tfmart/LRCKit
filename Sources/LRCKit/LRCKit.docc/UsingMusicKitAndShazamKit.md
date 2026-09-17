# Using MusicKit and ShazamKit

Use catalog or recognized track metadata to find lyrics and follow playback.

## Overview

Import these frameworks in your app and pass their metadata to LRCKit. Match by
title and artist; Apple Music and Shazam identifiers are not LRCLIB ``TrackID`` values.

### MusicKit

Map a [Song](https://developer.apple.com/documentation/musickit/song) to ``TrackQuery``,
converting its optional duration from seconds to `Duration`.

```swift
import LRCKit
import MusicKit

func lyricsQuery(for song: Song) throws -> TrackQuery {
    let duration: Duration? = song.duration.flatMap { seconds in
        guard seconds.isFinite, (1...3600).contains(seconds) else { return nil }
        return .seconds(seconds)
    }
    return try TrackQuery(
        title: song.title,
        artist: song.artistName,
        album: song.albumTitle,
        duration: duration
    )
}
```

Call `try await client.lyrics(for: lyricsQuery(for: song))` to retrieve the record.

### ShazamKit

A recognized [SHMediaItem](https://developer.apple.com/documentation/shazamkit/shmediaitem)
has optional title and artist properties. Leave unknown album and track duration unset.

```swift
import LRCKit
import ShazamKit

func lyricsQuery(for item: SHMediaItem) throws -> TrackQuery? {
    guard let title = item.title, let artist = item.artist else { return nil }
    return try TrackQuery(title: title, artist: artist)
}
```

### Playback and async sequences

Convert MusicKit's `playbackTime` to `Duration` and call ``SyncedLyrics/lines(at:)``.
Check that the seconds value is finite, nonnegative, and below `Double(Int64.max)`
before using `.seconds(...)`. For recognized audio, Shazam's
[predictedCurrentMatchOffset](https://developer.apple.com/documentation/shazamkit/shmatchedmediaitem/predictedcurrentmatchoffset)
estimates the playback position. Match offsets and captured sample lengths are not
the track duration used for lookup. Positions must use the same recording and time
origin as the lyrics; LRC offsets are not applied automatically.

An app-provided async sequence of playback positions can select cues with
`positions.map { lyrics.lines(at: $0) }`. Follow actual positions so pauses and seeks
stay synchronized. ShazamKit's
[SHManagedSession.results](https://developer.apple.com/documentation/shazamkit/shmanagedsession/results)
also supplies an async sequence of recognition events. Fetch lyrics when the track
changes and cancel outdated lookups; cue changes only require local selection.
