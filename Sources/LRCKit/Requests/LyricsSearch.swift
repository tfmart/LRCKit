import Foundation

/// Criteria for finding a list of lyric records.
///
/// Use `keyword(_:)` to search across track, artist, and album names, or
/// `track(title:artist:album:)` to search individual fields.
public struct LyricsSearch: Sendable, Hashable {

    let mode: Mode

    /// Creates a search across track titles, artist names, and album names.
    ///
    /// - Parameter text: A nonblank search phrase.
    /// - Returns: Criteria suitable for ``LRCLIBClient/search(_:)``.
    /// - Throws: ``ValidationError`` if the phrase is blank.
    public static func keyword(_ text: String) throws -> Self {
        try requireText(text, field: "keyword")
        return Self(mode: .keyword(text))
    }

    /// Creates a search with a required title and optional artist and album filters.
    ///
    /// - Parameters:
    ///   - title: A nonblank phrase to search for in track titles.
    ///   - artist: A phrase to search for in artist names, or `nil` to omit the filter.
    ///   - album: A phrase to search for in album names, or `nil` to omit the filter.
    /// - Returns: Criteria suitable for ``LRCLIBClient/search(_:)``.
    /// - Throws: ``ValidationError`` if the title is blank.
    public static func track(title: String, artist: String? = nil, album: String? = nil) throws -> Self {
        try requireText(title, field: "title")
        return Self(mode: .track(title: title, artist: artist, album: album))
    }
}
