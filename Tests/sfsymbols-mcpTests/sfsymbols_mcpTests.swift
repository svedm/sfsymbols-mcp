import Testing
@testable import sfsymbols_mcp

@Test func listReturnsThousandsOfSymbols() throws {
    let service = try SFSymbolsService()
    let names = service.list()
    #expect(names.count > 5000)
    #expect(names.contains("heart.fill"))
    #expect(names.contains("star"))
    #expect(names == names.sorted())
}

@Test func searchRanksExactNameFirst() throws {
    let service = try SFSymbolsService()
    let results = service.search("heart")
    #expect(results.first == "heart")
    #expect(results.contains("heart.fill"))
}

@Test func searchMatchesKeywords() throws {
    let service = try SFSymbolsService()
    let results = service.search("weather")
    #expect(!results.isEmpty)
}

@Test func searchRespectsLimit() throws {
    let service = try SFSymbolsService()
    let results = service.search("circle", limit: 5)
    #expect(results.count == 5)
}

@Test func exportProducesValidVectorSVG() async throws {
    let service = try SFSymbolsService()
    let svg = try await service.export(name: "heart.fill")
    #expect(svg.contains("<svg"))
    #expect(svg.contains("<path"))
    #expect(svg.contains("viewBox="))
    #expect(svg.contains("fill=\"currentColor\""))
    #expect(!svg.contains("<image"))
}

@Test func exportHonorsFill() async throws {
    let service = try SFSymbolsService()
    let svg = try await service.export(name: "star", fill: "#FF0000")
    #expect(svg.contains("fill=\"#FF0000\""))
}

@Test func exportUnknownSymbolThrows() async throws {
    let service = try SFSymbolsService()
    await #expect(throws: VectorGlyphError.self) {
        try await service.export(name: "definitely.not.a.symbol.xyz")
    }
}

@Test func searchNegativeLimitReturnsEmptyWithoutCrashing() throws {
    let service = try SFSymbolsService()
    #expect(service.search("circle", limit: -5).isEmpty)
    #expect(service.search("circle", limit: 0).isEmpty)
}

@Test func exportClampsHugePointSizeInsteadOfCrashing() async throws {
    let service = try SFSymbolsService()
    let svg = try await service.export(name: "heart.fill", pointSize: 1e18)
    #expect(svg.contains("<svg"))
    #expect(svg.contains("<path"))
    #expect(!svg.contains("inf"))
    #expect(!svg.contains("nan"))
}

@Test func repeatedCatalogCreationStaysStable() async throws {
    for _ in 0..<40 {
        let service = try SFSymbolsService()
        let svg = try await service.export(name: "star.fill")
        #expect(svg.contains("<path"))
    }
}
