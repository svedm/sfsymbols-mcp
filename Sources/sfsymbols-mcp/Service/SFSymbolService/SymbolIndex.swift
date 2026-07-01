import Foundation

struct SymbolIndex: Sendable {
    private let releaseByName: [String: String]
    private let keywordsByName: [String: [String]]
    private let aliasToName: [String: String]
    private let sortedNames: [String]

    enum LoadError: Error, CustomStringConvertible {
        case missingResource(String)
        case malformed(String)

        var description: String {
            switch self {
            case .missingResource(let path): "Не удалось прочитать ресурс: \(path)"
            case .malformed(let path): "Неожиданный формат plist: \(path)"
            }
        }
    }

    var numberOfSymbols: Int { sortedNames.count }

    init(resourcesPath: String = Constants.coreGlyphsResourcesPath) throws {
        let availabilityPath = "\(resourcesPath)/name_availability.plist"
        let searchPath = "\(resourcesPath)/symbol_search.plist"
        let aliasesPath = "\(resourcesPath)/name_aliases.strings"

        let availability = try Self.loadPlist(availabilityPath)
        guard let symbols = availability["symbols"] as? [String: String] else {
            throw LoadError.malformed(availabilityPath)
        }
        releaseByName = symbols
        sortedNames = symbols.keys.sorted()

        keywordsByName = (try? Self.loadPlist(searchPath))
            .flatMap { $0 as? [String: [String]] } ?? [:]

        aliasToName = (try? Self.loadPlist(aliasesPath))
            .flatMap { $0 as? [String: String] } ?? [:]
    }

    private static func loadPlist(_ path: String) throws -> [String: Any] {
        guard let data = FileManager.default.contents(atPath: path) else {
            throw LoadError.missingResource(path)
        }
        let plist: Any
        do {
            plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        } catch {
            throw LoadError.malformed(path)
        }
        guard let dictionary = plist as? [String: Any] else {
            throw LoadError.malformed(path)
        }
        return dictionary
    }

    func contains(_ name: String) -> Bool {
        releaseByName[name] != nil
    }

    func availability(of name: String) -> String? {
         releaseByName[name]
    }

    func allSymbolNames() -> [String] {
        sortedNames
    }

    func search(_ query: String, limit: Int? = nil) -> [String] {
        let needle = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard !needle.isEmpty else { return [] }

        var bestRank: [String: Int] = [:]
        func offer(_ name: String, _ rank: Int) {
            guard releaseByName[name] != nil else { return }
            if let current = bestRank[name], current <= rank { return }
            bestRank[name] = rank
        }

        for name in sortedNames {
            let lower = name.lowercased()
            if lower == needle {
                offer(name, 0)
            } else if lower.hasPrefix(needle) {
                offer(name, 1)
            } else if lower.contains(needle) {
                offer(name, 2)
            }
        }

        for (name, keywords) in keywordsByName {
            if keywords.contains(where: { $0.lowercased().contains(needle) }) {
                offer(name, 3)
            }
        }

        for (alias, name) in aliasToName where alias.lowercased().contains(needle) {
            offer(name, 3)
        }

        let ranked = bestRank.keys.sorted { lhs, rhs in
            let lr = bestRank[lhs]!, rr = bestRank[rhs]!
            return lr == rr ? lhs < rhs : lr < rr
        }

        if let limit {
            return Array(ranked.prefix(max(0, limit)))
        }
        return ranked
    }
}
