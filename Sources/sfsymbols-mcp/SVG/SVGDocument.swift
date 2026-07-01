import CoreGraphics
import Foundation

enum SVGDocument {
    static func make(
        outline: GlyphOutline,
        title: String,
        fill: String = "currentColor"
    ) -> String {
        let box = outline.boundingBox
        let width = Int(box.width.rounded(.up))
        let height = Int(box.height.rounded(.up))
        let viewBox = "\(SVGHelpers.format(box.minX)) \(SVGHelpers.format(box.minY)) "
            + "\(SVGHelpers.format(box.width)) \(SVGHelpers.format(box.height))"

        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="\(height)" viewBox="\(viewBox)">
          <title>\(escape(title))</title>
          <path d="\(outline.pathData)" fill="\(fill)"/>
        </svg>
        """
    }

    private static func escape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}
