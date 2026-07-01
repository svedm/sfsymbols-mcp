import Foundation
import MCP

struct SFSymbolsMCPServer {
    let service: SFSymbolsService

    func run() async throws {
        let server = Server(
            name: "sfsymbols-mcp",
            version: "0.1.0",
            capabilities: .init(tools: .init(listChanged: false))
        )

        await server.withMethodHandler(ListTools.self) { _ in
            .init(tools: Self.tools)
        }

        await server.withMethodHandler(CallTool.self) { [service] params in
            await Self.handle(call: params, service: service)
        }

        let transport = StdioTransport()
        try await server.start(transport: transport)
        await server.waitUntilCompleted()
    }

    private static let tools: [Tool] = [
        Tool(
            name: "list_symbols",
            description: "List available SF Symbol names, sorted alphabetically.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "limit": .object([
                        "type": .string("integer"),
                        "description": .string("Maximum number of names to return."),
                    ]),
                    "offset": .object([
                        "type": .string("integer"),
                        "description": .string("Number of names to skip from the start."),
                    ]),
                ]),
            ])
        ),
        Tool(
            name: "search_symbols",
            description: "Search SF Symbols by name, keyword, or alias.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "query": .object([
                        "type": .string("string"),
                        "description": .string("Search term, e.g. \"heart\", \"weather\", \"arrow\"."),
                    ]),
                    "limit": .object([
                        "type": .string("integer"),
                        "description": .string("Maximum number of matches to return."),
                    ]),
                ]),
                "required": .array([.string("query")]),
            ])
        ),
        Tool(
            name: "export_symbol",
            description: "Export an SF Symbol as a vector SVG document.",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "name": .object([
                        "type": .string("string"),
                        "description": .string("Exact SF Symbol name, e.g. \"heart.fill\"."),
                    ]),
                    "weight": .object([
                        "type": .string("string"),
                        "description": .string("Symbol weight: ultralight, thin, light, regular, medium, semibold, bold, heavy, black."),
                    ]),
                    "point_size": .object([
                        "type": .string("number"),
                        "description": .string("Point size that drives the outline scale (default 100)."),
                    ]),
                    "fill": .object([
                        "type": .string("string"),
                        "description": .string("SVG fill color (default \"currentColor\")."),
                    ]),
                ]),
                "required": .array([.string("name")]),
            ])
        ),
    ]

    private static func handle(
        call params: CallTool.Parameters,
        service: SFSymbolsService
    ) async -> CallTool.Result {
        do {
            switch params.name {
            case "list_symbols":
                return listSymbols(arguments: params.arguments, service: service)
            case "search_symbols":
                return try searchSymbols(arguments: params.arguments, service: service)
            case "export_symbol":
                return try await exportSymbol(arguments: params.arguments, service: service)
            default:
                return failure("Unknown tool: \(params.name)")
            }
        } catch {
            return failure("\(error)")
        }
    }

    private static func listSymbols(
        arguments: [String: Value]?,
        service: SFSymbolsService
    ) -> CallTool.Result {
        let all = service.list()
        let offset = max(0, arguments?["offset"]?.intValue ?? 0)
        let limit = arguments?["limit"]?.intValue

        let start = min(offset, all.count)
        var page = Array(all[start...])
        if let limit {
            page = Array(page.prefix(max(0, limit)))
        }

        let json = jsonText([
            "total": all.count,
            "offset": start,
            "count": page.count,
            "symbols": page,
        ])
        return success(json)
    }

    private static func searchSymbols(
        arguments: [String: Value]?,
        service: SFSymbolsService
    ) throws -> CallTool.Result {
        guard let query = arguments?["query"]?.stringValue else {
            return failure("Missing required argument: query")
        }
        let limit = arguments?["limit"]?.intValue
        let results = service.search(query, limit: limit)

        let json = jsonText([
            "query": query,
            "count": results.count,
            "symbols": results,
        ])
        return success(json)
    }

    private static func exportSymbol(
        arguments: [String: Value]?,
        service: SFSymbolsService
    ) async throws -> CallTool.Result {
        guard let name = arguments?["name"]?.stringValue else {
            return failure("Missing required argument: name")
        }
        let weight = arguments?["weight"]?.stringValue
            .flatMap { SymbolWeight(rawValue: $0.lowercased()) } ?? .regular
        let pointSize = arguments?["point_size"]?.doubleValue ?? 100
        let fill = arguments?["fill"]?.stringValue ?? "currentColor"

        let svg = try await service.export(
            name: name,
            weight: weight,
            pointSize: pointSize,
            fill: fill
        )
        return success(svg)
    }

    private static func success(_ text: String) -> CallTool.Result {
        .init(content: [.text(text: text, annotations: nil, _meta: nil)], isError: false)
    }

    private static func failure(_ text: String) -> CallTool.Result {
        .init(content: [.text(text: text, annotations: nil, _meta: nil)], isError: true)
    }

    private static func jsonText(_ object: [String: Any]) -> String {
        guard
            let data = try? JSONSerialization.data(
                withJSONObject: object,
                options: [.prettyPrinted, .sortedKeys]
            ),
            let text = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }
        return text
    }
}
