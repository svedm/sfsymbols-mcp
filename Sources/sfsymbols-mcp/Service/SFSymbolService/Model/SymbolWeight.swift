import ArgumentParser
import Foundation

enum SymbolWeight: String, CaseIterable, Sendable, ExpressibleByArgument {
    case ultralight
    case thin
    case light
    case regular
    case medium
    case semibold
    case bold
    case heavy
    case black

    init?(argument: String) {
        self.init(rawValue: argument.lowercased())
    }

    var coreUIWeight: Int {
        switch self {
        case .ultralight: 0
        case .thin: 1
        case .light: 2
        case .regular: 4
        case .medium: 5
        case .semibold: 6
        case .bold: 7
        case .heavy: 8
        case .black: 9
        }
    }
}
