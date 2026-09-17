import CryptoKit
import Foundation

/// A time-limited challenge used to authorize a lyrics submission or report.
///
/// Obtain a challenge from ``LRCLIBClient/requestChallenge()``, then call `solve()` to
/// receive a ``PublishToken``. The service allows five minutes to solve and use a challenge.
/// Each challenge can be solved only once through this object.
///
/// Most applications can use the client's convenience publishing and flagging methods,
/// which obtain and solve a challenge automatically.
public actor PublishChallenge {
    /// The server-provided prefix identifying this challenge.
    public nonisolated let prefix: String
    /// The hexadecimal SHA-256 threshold used to verify a solution.
    public nonisolated let target: String
    private let targetBytes: [UInt8]
    private let deadline: ContinuousClock.Instant
    private(set) var started = false

    init(prefix: String, target: String, deadline: ContinuousClock.Instant) throws {
        guard !prefix.isEmpty, !prefix.contains(":"),
            !prefix.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }),
            target.utf8.count == 64,
            target.utf8.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0) })
        else { throw LRCLIBError.invalidChallenge }
        var bytes: [UInt8] = []
        var index = target.startIndex
        for _ in 0..<32 {
            let next = target.index(index, offsetBy: 2)
            guard let byte = UInt8(target[index..<next], radix: 16) else { throw LRCLIBError.invalidChallenge }
            bytes.append(byte)
            index = next
        }
        self.prefix = prefix
        self.target = target
        self.targetBytes = bytes
        self.deadline = deadline
    }

    /// Solves the challenge and returns a token for one write.
    ///
    /// Solving may take time. Cancel the calling task to stop unnecessary work. A failed or
    /// cancelled attempt requires a fresh challenge.
    ///
    /// - Returns: A token usable until the original challenge expires.
    /// - Throws: ``LRCLIBError`` if the challenge is expired, invalid, or already attempted;
    ///   or `CancellationError` if the task is cancelled.
    public func solve() async throws -> PublishToken {
        try Task.checkCancellation()
        guard !started else { throw LRCLIBError.challengeAlreadySolved }
        started = true
        let nonce = try await Self.solve(prefix: prefix, target: targetBytes, deadline: deadline)
        return PublishToken(value: "\(prefix):\(nonce)", deadline: deadline)
    }

    @concurrent
    private static func solve(prefix: String, target: [UInt8], deadline: ContinuousClock.Instant) async throws -> UInt64
    {
        var nonce: UInt64 = 0
        while true {
            if nonce % 1024 == 0 {
                try Task.checkCancellation()
                guard ContinuousClock.now < deadline else { throw LRCLIBError.challengeExpired }
            }
            let digest = Array(SHA256.hash(data: Data("\(prefix)\(nonce)".utf8)))
            if digest == target || digest.lexicographicallyPrecedes(target) {
                try Task.checkCancellation()
                guard ContinuousClock.now < deadline else { throw LRCLIBError.challengeExpired }
                return nonce
            }
            guard nonce < .max else { throw LRCLIBError.invalidChallenge }
            nonce += 1
        }
    }
}
