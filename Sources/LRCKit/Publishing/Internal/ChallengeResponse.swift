struct ChallengeResponse: Decodable, Sendable {
    let prefix: String
    let target: String
}
