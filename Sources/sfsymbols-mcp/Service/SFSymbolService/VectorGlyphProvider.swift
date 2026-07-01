import CoreGraphics
import Foundation
import ObjectiveC.runtime

actor VectorGlyphProvider {
    private let assetCatalogPath: String
    private var catalog: LoadState = .idle

    private enum LoadState {
        case idle
        case loaded(AnyObject)
        case failed(VectorGlyphError)
    }

    init(assetCatalogPath: String? = nil) {
        self.assetCatalogPath = assetCatalogPath
            ?? Constants.assetCatalogPaths.first { FileManager.default.fileExists(atPath: $0) }
            ?? Constants.assetCatalogPaths[0]
    }

    func outline(
        for name: String,
        weight: SymbolWeight,
        pointSize: Double
    ) throws -> GlyphOutline {
        let catalog = try loadedCatalog()

        guard let glyph = Self.namedVectorGlyph(
            in: catalog,
            name: name,
            glyphWeight: weight.coreUIWeight,
            pointSize: CGFloat(pointSize)
        ) else {
            throw VectorGlyphError.glyphUnavailable(name)
        }

        guard let path = Self.cgPath(from: glyph) else {
            throw VectorGlyphError.glyphUnavailable(name)
        }

        let box = path.boundingBoxOfPath
        guard !box.isNull, !box.isEmpty, box.width > 0, box.height > 0 else {
            throw VectorGlyphError.emptyOutline(name)
        }

        return GlyphOutline(pathData: Self.svgPathData(from: path), boundingBox: box)
    }

    private func loadedCatalog() throws -> AnyObject {
        switch catalog {
        case .loaded(let object):
            return object
        case .failed(let error):
            throw error
        case .idle:
            do {
                let object = try Self.makeCatalog(assetCatalogPath: assetCatalogPath)
                catalog = .loaded(object)
                return object
            } catch let error as VectorGlyphError {
                catalog = .failed(error)
                throw error
            }
        }
    }

    private static func makeCatalog(assetCatalogPath: String) throws -> AnyObject {
        Bundle(path: Constants.coreUIFrameworkPath)?.load()

        guard let catalogClass = NSClassFromString("CUICatalog") as? NSObject.Type else {
            throw VectorGlyphError.coreUIUnavailable
        }

        let instance = catalogClass.perform(NSSelectorFromString("alloc"))!
            .takeRetainedValue()

        typealias InitImplementation = @convention(c) (
            AnyObject, Selector, NSURL, AutoreleasingUnsafeMutablePointer<NSError?>?
        ) -> AnyObject?
        let selector = NSSelectorFromString("initWithURL:error:")
        guard let method = class_getInstanceMethod(catalogClass, selector) else {
            throw VectorGlyphError.coreUIUnavailable
        }
        let initialize = unsafeBitCast(method_getImplementation(method), to: InitImplementation.self)

        let url = NSURL(fileURLWithPath: assetCatalogPath)
        var error: NSError?
        guard let catalog = initialize(instance, selector, url, &error) else {
            throw VectorGlyphError.catalogLoadFailed(
                url: assetCatalogPath,
                underlying: error?.localizedDescription
            )
        }
        return catalog
    }

    private static func namedVectorGlyph(
        in catalog: AnyObject,
        name: String,
        glyphWeight: Int,
        pointSize: CGFloat
    ) -> AnyObject? {
        let selector = NSSelectorFromString(
            "namedVectorGlyphWithName:scaleFactor:deviceIdiom:glyphSize:glyphWeight:glyphPointSize:appearanceName:"
        )
        guard let method = class_getInstanceMethod(type(of: catalog), selector) else {
            return nil
        }

        typealias GlyphImplementation = @convention(c) (
            AnyObject, Selector, NSString, CGFloat, Int, Int, Int, CGFloat, NSString?
        ) -> AnyObject?
        let call = unsafeBitCast(method_getImplementation(method), to: GlyphImplementation.self)

        return call(catalog, selector, name as NSString, 2.0, 0, 1, glyphWeight, pointSize, nil)
    }

    private static func cgPath(from glyph: AnyObject) -> CGPath? {
        let selector = NSSelectorFromString("CGPath")
        guard glyph.responds(to: selector),
              let result = glyph.perform(selector)
        else {
            return nil
        }
        return Unmanaged<CGPath>.fromOpaque(result.toOpaque()).takeUnretainedValue()
    }

    private static func svgPathData(from path: CGPath) -> String {
        var data = ""
        path.applyWithBlock { element in
            let points = element.pointee.points
            switch element.pointee.type {
            case .moveToPoint:
                data += "M\(SVGHelpers.format(points[0].x)) \(SVGHelpers.format(points[0].y))"
            case .addLineToPoint:
                data += "L\(SVGHelpers.format(points[0].x)) \(SVGHelpers.format(points[0].y))"
            case .addQuadCurveToPoint:
                data += "Q\(SVGHelpers.format(points[0].x)) \(SVGHelpers.format(points[0].y)) "
                    + "\(SVGHelpers.format(points[1].x)) \(SVGHelpers.format(points[1].y))"
            case .addCurveToPoint:
                data += "C\(SVGHelpers.format(points[0].x)) \(SVGHelpers.format(points[0].y)) "
                    + "\(SVGHelpers.format(points[1].x)) \(SVGHelpers.format(points[1].y)) "
                    + "\(SVGHelpers.format(points[2].x)) \(SVGHelpers.format(points[2].y))"
            case .closeSubpath:
                data += "Z"
            @unknown default:
                break
            }
        }
        return data
    }
}
