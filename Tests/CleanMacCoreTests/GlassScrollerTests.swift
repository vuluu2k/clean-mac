import AppKit
import Testing
@testable import CleanMac

/// Renders the knob offscreen and checks every fully covered pixel is ≥7:1 against its background.
@MainActor @Test(arguments: [
    (NSAppearance.Name.aqua, false, NSColor(srgbRed: 0.925, green: 0.925, blue: 0.925, alpha: 1)),   // light window
    (NSAppearance.Name.darkAqua, false, NSColor(srgbRed: 0.118, green: 0.118, blue: 0.118, alpha: 1)), // dark window
    (NSAppearance.Name.aqua, true, NSColor(srgbRed: 0.04, green: 0.09, blue: 0.10, alpha: 1)),         // dark sidebar
])
func glassScrollerKnobMeetsAAAContrast(appearance: NSAppearance.Name, onDark: Bool, background: NSColor) throws {
    let scroller = GlassScroller(frame: NSRect(x: 0, y: 0, width: 12, height: 200))
    scroller.appearance = NSAppearance(named: appearance)
    scroller.onDark = onDark
    scroller.isEnabled = true
    scroller.knobProportion = 0.3
    scroller.doubleValue = 0.4
    let shape = scroller.knobShape
    #expect(shape.width == 6 && shape.height > 20 && abs(shape.midX - 6) < 0.01)

    scroller.hovering = true
    #expect(scroller.knobShape.width == 8)
    scroller.hovering = false

    let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 12, pixelsHigh: 200, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)?
        .retagging(with: .sRGB))
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    background.setFill(); NSRect(x: 0, y: 0, width: 12, height: 200).fill()
    scroller.effectiveAppearance.performAsCurrentDrawingAppearance { scroller.drawKnob() }
    NSGraphicsContext.restoreGraphicsState()

    func luminance(_ c: NSColor) -> Double {
        let c = c.usingColorSpace(.sRGB)!
        let f = { (v: CGFloat) in v <= 0.04045 ? Double(v) / 12.92 : pow((Double(v) + 0.055) / 1.055, 2.4) }
        return 0.2126 * f(c.redComponent) + 0.7152 * f(c.greenComponent) + 0.0722 * f(c.blueComponent)
    }
    let bg = luminance(background)
    var worst = Double.infinity
    let core = shape.insetBy(dx: 1, dy: 1 + shape.width / 2)  // skip anti-aliased edges and rounded caps
    for x in Int(core.minX)..<Int(core.maxX) {
        for y in Int(core.minY)..<Int(core.maxY) {
            let pixel = try #require(rep.colorAt(x: x, y: 199 - y))  // bitmap rows run top-down
            let l = luminance(pixel)
            worst = min(worst, (max(l, bg) + 0.05) / (min(l, bg) + 0.05))
        }
    }
    #expect(worst >= 7, "worst knob contrast \(worst)")
}
