import Foundation

/// A report concerning a record's currently published lyrics.
///
/// Use a report to identify issues such as incorrect text or track metadata. Include
/// an explanation when it would help the service review the record.
public struct FlagRequest: Sendable, Hashable {
    /// The identifier of the record to report.
    public let trackID: TrackID
    /// An optional explanation of the issue.
    public let reason: String?

    /// Creates a report for an existing lyric record.
    ///
    /// - Parameters:
    ///   - trackID: The identifier returned by a lookup or search.
    ///   - reason: A description of the issue, or `nil` to submit without an explanation.
    public init(trackID: TrackID, reason: String? = nil) {
        self.trackID = trackID
        self.reason = reason
    }
}
