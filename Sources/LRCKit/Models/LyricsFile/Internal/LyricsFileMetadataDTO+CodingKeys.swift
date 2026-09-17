extension LyricsFileMetadataDTO {
    enum CodingKeys: String, CodingKey {
        case title
        case artist
        case album
        case durationMilliseconds = "duration_ms"
        case offsetMilliseconds = "offset_ms"
        case language
        case instrumental
    }
}
