import CoreGraphics
import SwiftUI
import Testing
@testable import Brickson

/// The edge a dimmed Settings row draws (`SettingsRowButtonStyle`) has the
/// rows' one corner, the corner the filled row has, so a row keeps its
/// shape as it dims and comes back (docs/DECISIONS.md, "Concentric
/// corners"). Measured on pixels, as `CornerShapesTests` measures its
/// shapes: the dimmed row is drawn with `ImageRenderer`, then rounded
/// rectangles of nearby radii, and a capsule, are drawn the same way, and
/// the drawing that matches it best gives the corner the row drew.
struct SettingsRowEdgeTests {
    /// A row several lines tall, where a capsule's corner, half the
    /// height (80 points), and the rows' corner differ.
    private static let size = CGSize(width: 240, height: 160)
    /// Two pixels to a point, as on a 2x screen: half a point is a pixel.
    private static let scale: CGFloat = 2
    /// How far either side of the rows' corner the measure looks, in
    /// points.
    private static let searchRange: CGFloat = 4

    /// The rows' one corner (`SettingsRowButtonStyle.shape`).
    private static let corner = SettingsMetrics.rowHeight / 2 + SettingsRowButtonStyle.systemVerticalInset

    /// The red, green and blue of every pixel of `view` drawn at `size`,
    /// or nil if it drew at another size or not at all.
    private static func pixels(of view: some View) -> [UInt8]? {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = scale
        guard let image = renderer.cgImage else { return nil }
        let width = image.width
        let height = image.height
        guard width == Int(size.width * scale), height == Int(size.height * scale),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
              )
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data else { return nil }
        let bytes = data.bindMemory(to: UInt8.self, capacity: width * height * 4)
        var colours = [UInt8](repeating: 0, count: width * height * 3)
        for pixel in 0..<(width * height) {
            colours[pixel * 3] = bytes[pixel * 4]
            colours[pixel * 3 + 1] = bytes[pixel * 4 + 1]
            colours[pixel * 3 + 2] = bytes[pixel * 4 + 2]
        }
        return colours
    }

    /// A dimmed row as Settings draws it, with no words, so its edge is
    /// all it draws on the screen's colour.
    private static var dimmedRow: some View {
        Button {} label: { Color.clear }
            .settingsRowStyle()
            .disabled(true)
    }

    /// The dimmed look's own drawing (`SettingsRowButton`) with `shape`
    /// for its edge: the screen's colour, and a 2-point primary edge.
    private static func edge(_ shape: some InsettableShape) -> some View {
        ZStack {
            Rectangle().fill(Palette.screen)
            shape.strokeBorder(Color.primary, lineWidth: 2)
        }
    }

    /// The sum, over every pixel, of how far apart two drawings' colours
    /// are.
    private static func difference(_ one: [UInt8], _ other: [UInt8]) -> Int {
        zip(one, other).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
    }

    /// Fails if a dimmed row's edge is drawn with any corner but the
    /// rows' one, within half a point (a pixel at 2x): a capsule, as the
    /// system's border shape drew it when stroked on its own on the Mac's
    /// iPhone 17 at the largest text size, a rounded rectangle of another
    /// radius, which matches a candidate at the edge of the search, or the
    /// circular curve, where the filled row has Apple's continuous one.
    /// Fails, too, if the row draws no edge at all.
    @Test func aDimmedRowsEdgeHasTheRowsCorner() throws {
        let drawn = try #require(Self.pixels(of: Self.dimmedRow), "the dimmed row drew nothing at \(Self.size)")
        let blank = try #require(Self.pixels(of: Rectangle().fill(Palette.screen)), "the screen drew nothing")
        try #require(Self.difference(drawn, blank) > 0, "the dimmed row drew no edge")

        typealias Candidate = (name: String, radius: CGFloat, isContinuous: Bool, difference: Int)
        let capsule = try #require(Self.pixels(of: Self.edge(Capsule())), "the capsule drew nothing")
        var candidates: [Candidate] = [
            ("a capsule", min(Self.size.width, Self.size.height) / 2, true, Self.difference(drawn, capsule)),
        ]
        for radius in stride(from: Self.corner - Self.searchRange, through: Self.corner + Self.searchRange, by: 0.5) {
            for isContinuous in [true, false] {
                let shape = RoundedRectangle(cornerRadius: radius, style: isContinuous ? .continuous : .circular)
                let pixels = try #require(Self.pixels(of: Self.edge(shape)), "a \(radius)-point corner drew nothing")
                let name = "a \(radius)-point \(isContinuous ? "continuous" : "circular") corner"
                candidates.append((name, radius, isContinuous, Self.difference(drawn, pixels)))
            }
        }
        // On a tie, the first wins: the capsule, then the smaller radius,
        // so a drawing that does not change with the radius never matches
        // the rows' corner.
        let best = try #require(candidates.min { $0.difference < $1.difference })
        #expect(
            abs(best.radius - Self.corner) <= 0.5 && best.isContinuous,
            "the rows' corner is \(Self.corner) points, continuous; the dimmed edge drew most like \(best.name) (off by \(best.difference))"
        )
    }
}
