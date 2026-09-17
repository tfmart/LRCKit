import Foundation
import Yams

/// A Lyricsfile document containing track metadata and plain or synchronized lyrics.
///
/// The supported 1.0 draft stores line and word positions in integer milliseconds.
/// LRCKit exposes these positions as `Duration`, preserves overlaps and optional ends,
/// and retains the original YAML for export.
///
/// Use `lines` for timed display and `plain` for the independent unsynchronized text.
/// To construct a new document, provide ``LyricsFile/Metadata`` and optional
/// ``LyricLine`` values. Unknown format versions are rejected.
public struct LyricsFile: Sendable, Hashable {

    /// The supported version declared by the document.
    public let version: Version
    /// The track details and optional timing metadata.
    public let metadata: Metadata
    /// Timed lines in source order, including equal start times and overlapping vocals.
    public let lines: [LyricLine]
    /// The independent unsynchronized text, which may contain additional labels or annotations.
    public let plain: PlainLyrics?
    /// The original YAML source, or generated YAML when created from typed values.
    public let yaml: String

    /// Parses and validates a Lyricsfile 1.0 document.
    ///
    /// Unknown fields remain available in the original `yaml` source. The parser rejects
    /// multiple documents, duplicate keys, custom tags, anchors and aliases, and invalid timing.
    /// The input may contain at most 2,000,000 UTF-8 bytes; its parsed structure may be at most
    /// 32 levels deep.
    ///
    /// - Parameter yaml: A YAML document with version `"1.0"` and required track metadata.
    /// - Throws: ``LyricsFileError`` when the version, structure, content, or timing is invalid.
    public init(yaml: String) throws {
        guard yaml.utf8.count <= 2_000_000 else { throw LyricsFileError.documentTooLarge }
        do {
            let parser = try Yams.Parser(yaml: yaml)
            guard let root = try parser.singleRoot(), case .mapping = root else {
                throw LyricsFileError.invalidDocument("Expected one YAML mapping")
            }
            // Yams stores weak anchor references; keep its parser alive through validation.
            try withExtendedLifetime(parser) { try Self.validate(root, depth: 0) }
            let dto = try YAMLDecoder().decode(LyricsFileDTO.self, from: root)
            guard let version = Version(rawValue: dto.version) else {
                throw LyricsFileError.unsupportedVersion(dto.version)
            }
            let metadata = try dto.metadata.value()
            let lines = try (dto.lines ?? []).map { try $0.value() }
            let plain = dto.plain.map(PlainLyrics.init)
            try Self.validateContent(metadata: metadata, lines: lines, plain: plain)
            self.version = version
            self.metadata = metadata
            self.lines = lines
            self.plain = plain
            self.yaml = yaml
        } catch let error as LyricsFileError {
            throw error
        } catch {
            throw LyricsFileError.invalidDocument(String(describing: error))
        }
    }

    /// Creates a Lyricsfile 1.0 document from track metadata and lyrics.
    ///
    /// - Parameters:
    ///   - metadata: Track information. Instrumental tracks must have no lyric content.
    ///   - lines: Optional timed lines, preserved in the order supplied.
    ///   - plain: Optional independent plain text, including any labels or blank lines.
    /// - Throws: ``LyricsFileError`` if an instrumental track contains lyrics or YAML encoding fails.
    public init(metadata: Metadata, lines: [LyricLine] = [], plain: PlainLyrics? = nil) throws {
        try Self.validateContent(metadata: metadata, lines: lines, plain: plain)
        self.version = .v1
        self.metadata = metadata
        self.lines = lines
        self.plain = plain
        do {
            self.yaml = try YAMLEncoder().encode(LyricsFileDTO(metadata: metadata, lines: lines, plain: plain))
        } catch {
            throw LyricsFileError.invalidDocument(String(describing: error))
        }
    }

    private static func validateContent(metadata: Metadata, lines: [LyricLine], plain: PlainLyrics?) throws {
        if metadata.instrumental, !lines.isEmpty || !(plain?.text.isEmpty ?? true) {
            throw LyricsFileError.instrumentalContainsLyrics
        }
    }

    private static func validate(_ node: Node, depth: Int) throws {
        guard depth <= 32 else { throw LyricsFileError.invalidDocument("YAML nesting exceeds 32 levels") }
        guard node.anchor == nil else {
            throw LyricsFileError.invalidDocument("YAML anchors and aliases are unsupported")
        }
        if case .alias = node { throw LyricsFileError.invalidDocument("YAML aliases are unsupported") }
        let allowed = ["str", "int", "bool", "null", "map", "seq"].map { "tag:yaml.org,2002:" + $0 }
        guard allowed.contains(node.tag.rawValue) else {
            throw LyricsFileError.invalidDocument("Unsupported YAML tag: \(node.tag.rawValue)")
        }
        switch node {
        case .mapping(let mapping):
            for (key, value) in mapping {
                guard key.tag.rawValue == "tag:yaml.org,2002:str", let name = key.string else {
                    throw LyricsFileError.invalidDocument("Mapping keys must be strings")
                }
                let expected: String?
                switch name {
                case "version", "title", "artist", "album", "language", "plain", "text": expected = "str"
                case "duration_ms", "offset_ms", "start_ms", "end_ms": expected = "int"
                case "instrumental": expected = "bool"
                case "metadata": expected = "map"
                case "lines", "words": expected = "seq"
                default: expected = nil
                }
                if let expected, value.tag.rawValue != "tag:yaml.org,2002:null",
                    value.tag.rawValue != "tag:yaml.org,2002:" + expected
                {
                    throw LyricsFileError.invalidDocument("Invalid type for \(name)")
                }
                try validate(value, depth: depth + 1)
            }
        case .sequence(let sequence):
            for child in sequence { try validate(child, depth: depth + 1) }
        case .scalar, .alias: break
        }
    }
}
