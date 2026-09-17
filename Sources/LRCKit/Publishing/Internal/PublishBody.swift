struct PublishBody: Encodable {
    let trackName: String
    let artistName: String
    let albumName: String
    let duration: Double
    let plainLyrics: String?
    let syncedLyrics: String?
    let lyricsfile: String?

    init(_ request: PublishRequest) {
        trackName = request.track.title
        artistName = request.track.artist
        albumName = request.track.album
        duration = seconds(request.track.duration)
        switch request.lyrics {
        case .instrumental:
            plainLyrics = ""
            syncedLyrics = ""
            lyricsfile = nil
        case .plain(let plain):
            plainLyrics = plain.text
            syncedLyrics = nil
            lyricsfile = nil
        case .synced(let synced, let plain):
            plainLyrics = plain?.text
            syncedLyrics = synced.lrc
            lyricsfile = nil
        case .lyricsFile(let file):
            plainLyrics = nil
            syncedLyrics = nil
            lyricsfile = file.yaml
        }
    }
}
