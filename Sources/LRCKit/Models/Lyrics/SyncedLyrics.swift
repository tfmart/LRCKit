import Foundation

/// Line-synchronized lyrics parsed from the LRC format.
///
/// Each line has a `Duration` measured from the beginning of the recording. Repeated
/// timestamps produce separate lines, and equal timestamps keep their source order.
/// Empty timed lines are retained so a player can clear the previous lyric.
///
/// ```swift
/// let lyrics = try SyncedLyrics(lrc: "[00:01.250]Hello\n[00:03.000]")
/// let visible = lyrics.lines(at: .milliseconds(1_500))
/// ```
///
/// This type supports line synchronization. Inline enhanced-LRC word tags remain text;
/// use ``LyricsFile`` for typed word synchronization. Original LRC is available for export
/// through `lrc`.
public struct SyncedLyrics: Sendable, Hashable {

    /// The lyric lines sorted by timestamp, preserving source order when timestamps are equal.
    public let lines: [Line]
    /// Metadata tags in source order, including repeated or unrecognized tags.
    public let metadata: [Metadata]
    /// The original LRC source, or canonical LRC when created from typed lines.
    public let lrc: String

    /// The final LRC offset tag, or zero when no offset is provided.
    ///
    /// Line timestamps remain unchanged. Apply the offset according to your player's LRC
    /// timing convention when selecting lyrics for display.
    public var offset: Duration {
        for case .offset(let duration) in metadata.reversed() {
            return duration
        }
        return .zero
    }

    /// Parses LRC text and preserves its source for export.
    ///
    /// Recognizes metadata tags, repeated timestamps, a leading byte-order mark, and common
    /// line endings. Timestamp fractions may contain one, two, or three digits, or be omitted.
    ///
    /// - Parameter lrc: LRC text such as `[00:17.120]Example lyric`.
    /// - Throws: ``LRCParseError`` if a tag, timestamp, offset, or untimed text cannot be parsed.
    public init(lrc: String) throws {
        var lines: [Line] = []
        var metadata: [Metadata] = []
        let normalized = lrc.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        for (index, source) in normalized.components(separatedBy: "\n").enumerated() {
            var remaining = source[...]
            if index == 0, remaining.first == "\u{FEFF}" { remaining.removeFirst() }
            if remaining.trimmingCharacters(in: .whitespaces).isEmpty { continue }
            var timestamps: [Duration] = []
            var hadMetadata = false
            while remaining.first == "[" {
                guard let close = remaining.firstIndex(of: "]") else {
                    throw LRCParseError(line: index + 1, reason: .malformedTag)
                }
                let tag = String(remaining[remaining.index(after: remaining.startIndex)..<close])
                // Once timing tags end, bracketed lyric text such as [Chorus] is literal.
                if !timestamps.isEmpty, tag.first?.isNumber != true { break }
                remaining = remaining[remaining.index(after: close)...]
                if tag.first?.isNumber == true {
                    do { timestamps.append(try Self.parseTimestamp(tag)) } catch {
                        throw LRCParseError(line: index + 1, reason: .invalidTimestamp)
                    }
                } else {
                    guard let colon = tag.firstIndex(of: ":") else {
                        throw LRCParseError(line: index + 1, reason: .malformedTag)
                    }
                    let name = String(tag[..<colon])
                    let value = String(tag[tag.index(after: colon)...])
                    guard !name.isEmpty else { throw LRCParseError(line: index + 1, reason: .malformedTag) }
                    switch name.lowercased() {
                    case "ti": metadata.append(.title(value))
                    case "ar": metadata.append(.artist(value))
                    case "al": metadata.append(.album(value))
                    case "by": metadata.append(.author(value))
                    case "offset":
                        guard let offset = Int64(value.trimmingCharacters(in: .whitespaces)) else {
                            throw LRCParseError(line: index + 1, reason: .invalidOffset)
                        }
                        metadata.append(.offset(.milliseconds(offset)))
                    default: metadata.append(.tag(name: name, value: value))
                    }
                    hadMetadata = true
                }
            }
            if timestamps.isEmpty {
                guard hadMetadata, remaining.trimmingCharacters(in: .whitespaces).isEmpty else {
                    throw LRCParseError(line: index + 1, reason: .untimedText)
                }
            } else {
                for timestamp in timestamps {
                    lines.append(try Line(timestamp: timestamp, text: String(remaining)))
                }
            }
        }
        self.lines = Self.sorted(lines)
        self.metadata = metadata
        self.lrc = lrc
    }

    /// Creates synchronized lyrics and canonical LRC from typed lines.
    ///
    /// - Parameter lines: The lines to include. They are sorted by timestamp; equal timestamps
    ///   preserve the order provided. The resulting document has no metadata tags.
    /// - Throws: ``ValidationError`` if a timestamp cannot be expressed as signed 64-bit milliseconds.
    public init(lines: [Line]) throws {
        self.lines = Self.sorted(lines)
        self.metadata = []
        self.lrc = try self.lines.map {
            let milliseconds = try exactMilliseconds($0.timestamp)
            let seconds = String(format: "%02lld.%03lld", (milliseconds / 1_000) % 60, milliseconds % 1_000)
            return "[\(milliseconds / 60_000):\(seconds)]\($0.text)"
        }.joined(separator: "\n")
    }

    /// Finds the lines associated with the latest cue at or before a playback position.
    ///
    /// - Parameter timestamp: Elapsed audio time. No LRC offset is applied automatically.
    /// - Returns: Every line at the most recent timestamp, or an empty array before the first cue.
    ///   Blank lines are included. After the final cue, the final group remains selected.
    public func lines(at timestamp: Duration) -> [Line] {
        var low = 0
        var high = lines.count
        while low < high {
            let middle = low + (high - low) / 2
            if lines[middle].timestamp <= timestamp { low = middle + 1 } else { high = middle }
        }
        guard low > 0 else { return [] }
        let last = low - 1
        var first = last
        while first > 0, lines[first - 1].timestamp == lines[last].timestamp { first -= 1 }
        return Array(lines[first...last])
    }

    private static func sorted(_ lines: [Line]) -> [Line] {
        lines.enumerated().sorted {
            $0.element.timestamp == $1.element.timestamp
                ? $0.offset < $1.offset : $0.element.timestamp < $1.element.timestamp
        }.map(\.element)
    }

    private static func parseTimestamp(_ text: String) throws -> Duration {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, asciiDigits(parts[0]), let minutes = Int64(parts[0]) else {
            throw ValidationError.invalidTimestamp
        }
        let secondParts = parts[1].split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(secondParts.count), secondParts[0].count == 2,
            asciiDigits(secondParts[0]), let seconds = Int64(secondParts[0]), seconds < 60
        else {
            throw ValidationError.invalidTimestamp
        }
        var fraction: Int64 = 0
        if secondParts.count == 2 {
            let digits = secondParts[1]
            guard (1...3).contains(digits.count), asciiDigits(digits), let value = Int64(digits) else {
                throw ValidationError.invalidTimestamp
            }
            fraction = value * (digits.count == 1 ? 100 : digits.count == 2 ? 10 : 1)
        }
        let (base, overflow) = minutes.multipliedReportingOverflow(by: 60_000)
        let (total, additionOverflow) = base.addingReportingOverflow(seconds * 1_000 + fraction)
        guard !overflow, !additionOverflow else { throw ValidationError.invalidTimestamp }
        return .milliseconds(total)
    }
    private static func asciiDigits(_ text: Substring) -> Bool {
        !text.isEmpty && text.utf8.allSatisfy { (48...57).contains($0) }
    }
}
