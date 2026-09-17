extension LyricsFileLineDTO {
    enum CodingKeys: String, CodingKey {
        case text
        case startMilliseconds = "start_ms"
        case endMilliseconds = "end_ms"
        case words
    }
}
