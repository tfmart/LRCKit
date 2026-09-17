import Foundation

/// Internal clock injection keeps cooldown tests deterministic without sleeping in tests.
struct RequestTiming: Sendable {
    let now: @Sendable () -> ContinuousClock.Instant
    let sleep: @Sendable (ContinuousClock.Instant) async throws -> Void

    static let live = Self(
        now: { ContinuousClock.now },
        sleep: { try await ContinuousClock().sleep(until: $0) }
    )
}
