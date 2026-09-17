import Foundation

func requireText(_ value: String, field: String) throws {
    guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw ValidationError.emptyField(field)
    }
}

func validateTiming(start: Duration, end: Duration?) throws {
    guard start >= .zero else { throw ValidationError.invalidTimestamp }
    _ = try exactMilliseconds(start)
    if let end {
        guard end >= start else { throw ValidationError.endBeforeStart }
        _ = try exactMilliseconds(end)
    }
}

func validateTrackDuration(_ duration: Duration) throws {
    guard duration >= .seconds(1), duration <= .seconds(3600) else {
        throw ValidationError.invalidDuration
    }
}
