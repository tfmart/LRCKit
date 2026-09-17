import Foundation

/// An expiring authorization token for one lyrics submission or report.
///
/// Obtain a token with ``PublishChallenge/solve()`` and pass it to a client's `publish`
/// or `flag` method. A token cannot authorize more than one attempted write, even if
/// the attempt fails. It expires with the challenge that created it.
///
/// The token's value is not exposed. Request and solve a fresh challenge when a new
/// token is needed.
public actor PublishToken {
    private var value: String?
    private let deadline: ContinuousClock.Instant

    init(value: String, deadline: ContinuousClock.Instant) {
        self.value = value
        self.deadline = deadline
    }

    func consume() throws -> String {
        try Task.checkCancellation()
        guard ContinuousClock.now < deadline else { throw LRCLIBError.challengeExpired }
        guard let value else { throw LRCLIBError.tokenAlreadyUsed }
        self.value = nil
        return value
    }
}
