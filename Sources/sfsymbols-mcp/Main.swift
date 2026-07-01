import ArgumentParser
import Foundation

@main
struct SFSymbolsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "sfsymbols-mcp",
        abstract: "List, search, and export Apple SF Symbols as SVG. Runs as an MCP server by default.",
        subcommands: [Serve.self, List.self, Search.self, Export.self],
        defaultSubcommand: Serve.self
    )
}

struct Serve: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Run the SF Symbols MCP server over stdio."
    )

    func run() async throws {
        let service = try SFSymbolsService()
        try await SFSymbolsMCPServer(service: service).run()
    }
}

struct List: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Print SF Symbol names, sorted alphabetically."
    )

    @Option(name: .shortAndLong, help: "Maximum number of names to print.")
    var limit: Int?

    func run() async throws {
        let service = try SFSymbolsService()
        let names = service.list()
        let shown = limit.map { Array(names.prefix(max(0, $0))) } ?? names
        FileHandle.standardError.write(Data("Total: \(service.numberOfSymbols)\n".utf8))
        print(shown.joined(separator: "\n"))
    }
}

struct Search: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Search SF Symbols by name, keyword, or alias."
    )

    @Argument(help: "Search term.")
    var query: String

    @Option(name: .shortAndLong, help: "Maximum number of matches to print.")
    var limit: Int?

    func run() async throws {
        let service = try SFSymbolsService()
        let results = service.search(query, limit: limit)
        FileHandle.standardError.write(Data("Found: \(results.count)\n".utf8))
        print(results.joined(separator: "\n"))
    }
}

struct Export: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Export an SF Symbol as a vector SVG."
    )

    @Argument(help: "Exact SF Symbol name, e.g. \"heart.fill\".")
    var name: String

    @Option(help: "Symbol weight (ultralight … black).")
    var weight: SymbolWeight = .regular

    @Option(name: .customLong("point-size"), help: "Point size driving the outline scale.")
    var pointSize: Double = 100

    @Option(help: "SVG fill color.")
    var fill: String = "currentColor"

    @Option(name: .shortAndLong, help: "Write the SVG to this path instead of stdout.")
    var output: String?

    func run() async throws {
        let service = try SFSymbolsService()
        let svg = try await service.export(
            name: name,
            weight: weight,
            pointSize: pointSize,
            fill: fill
        )

        guard let output else {
            print(svg)
            return
        }

        let url = URL(fileURLWithPath: output)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try svg.write(to: url, atomically: true, encoding: .utf8)
        FileHandle.standardError.write(Data("Saved \(name) → \(output)\n".utf8))
    }
}
