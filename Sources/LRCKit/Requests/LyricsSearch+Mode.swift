import Foundation

extension LyricsSearch {
    enum Mode: Sendable, Hashable {
        case keyword(String)
        case track(title: String, artist: String?, album: String?)
    }
}
