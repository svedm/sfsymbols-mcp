enum VectorGlyphError: Error, CustomStringConvertible {
    case coreUIUnavailable
    case catalogLoadFailed(url: String, underlying: String?)
    case glyphUnavailable(String)
    case emptyOutline(String)

    var description: String {
        switch self {
        case .coreUIUnavailable:
            "Private CoreUI is unavailable: CUICatalog class not found"
        case .catalogLoadFailed(let url, let underlying):
            "Failed to open glyph catalog at \(url): \(underlying ?? "unknown error")"
        case .glyphUnavailable(let name):
            "CoreUI returned no vector glyph for symbol \"\(name)\""
        case .emptyOutline(let name):
            "Symbol \"\(name)\" produced an empty outline"
        }
    }
}
