import CoreGraphics

struct GlyphOutline: Sendable {
    let pathData: String
    let boundingBox: CGRect
}
