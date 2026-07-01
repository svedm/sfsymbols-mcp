import Foundation

final class SFSymbolsService: Sendable {
    private let index: SymbolIndex
    private let glyphProvider: VectorGlyphProvider

    init() throws {
        index = try SymbolIndex()
        glyphProvider = VectorGlyphProvider()
    }

    var numberOfSymbols: Int {
        index.numberOfSymbols
    }

    func list() -> [String] {
        index.allSymbolNames()
    }

    func search(_ query: String, limit: Int? = nil) -> [String] {
        index.search(query, limit: limit)
    }

    func export(
        name: String,
        weight: SymbolWeight = .regular,
        pointSize: Double = 100,
        fill: String = "currentColor"
    ) async throws -> String {
        guard index.contains(name) else {
            throw VectorGlyphError.glyphUnavailable(name)
        }
        let clampedPointSize = min(max(pointSize, 1), 10_000)
        let outline = try await glyphProvider.outline(
            for: name,
            weight: weight,
            pointSize: clampedPointSize
        )
        return SVGDocument.make(outline: outline, title: name, fill: fill)
    }
}
