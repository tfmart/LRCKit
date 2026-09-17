import Foundation

func exactMilliseconds(_ duration: Duration) throws -> Int64 {
    let components = duration.components
    guard components.attoseconds % 1_000_000_000_000_000 == 0 else { throw ValidationError.invalidDuration }
    let (base, overflow) = components.seconds.multipliedReportingOverflow(by: 1_000)
    let (value, additionOverflow) = base.addingReportingOverflow(components.attoseconds / 1_000_000_000_000_000)
    guard !overflow, !additionOverflow else { throw ValidationError.invalidDuration }
    return value
}

func seconds(_ duration: Duration) -> Double {
    let components = duration.components
    return Double(components.seconds) + Double(components.attoseconds) / 1e18
}

func trackDuration(seconds: Double) throws -> Duration {
    guard seconds.isFinite, seconds >= 0, seconds < Double(Int64.max) else {
        throw ValidationError.invalidDuration
    }
    return .seconds(seconds)
}
