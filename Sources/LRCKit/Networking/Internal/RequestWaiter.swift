import Foundation

struct RequestWaiter {
    let id: UUID
    let continuation: CheckedContinuation<Void, any Error>
}
