import Foundation
import os

@testable import LRCKit

struct TestClock: Sendable {
    private let state = OSAllocatedUnfairLock(initialState: (now: ContinuousClock.now, sleeps: [Duration]()))

    var sleeps: [Duration] { state.withLock { $0.sleeps } }

    var timing: RequestTiming {
        RequestTiming(
            now: { state.withLock { $0.now } },
            sleep: { deadline in
                try Task.checkCancellation()
                state.withLock {
                    $0.sleeps.append($0.now.duration(to: deadline))
                    $0.now = max($0.now, deadline)
                }
            })
    }
}
