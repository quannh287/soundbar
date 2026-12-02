import AppKit

// Renders the AppIcon artwork to icon1024.png (then iconutil): one lit window on a dark plate.
let canvas: CGFloat = 1024
let inset: CGFloat = 100
let plate = CGRect(x: inset, y: inset, width: canvas - inset * 2, height: canvas - inset * 2)
let w = plate.width
let coral = NSColor(srgbRed: 0.80, green: 0.47, blue: 0.36, alpha: 1).cgColor // DESIGN.md accent

let image = NSImage(size: NSSize(width: canvas, height: canvas), flipped: false) { _ in
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.addPath(CGPath(roundedRect: plate, cornerWidth: w * 0.2237, cornerHeight: w * 0.2237, transform: nil))
    ctx.setFillColor(NSColor(srgbRed: 0.10, green: 0.09, blue: 0.10, alpha: 1).cgColor)
    ctx.fillPath()

    let lit = CGRect(x: plate.midX - w * 0.30, y: plate.midY - w * 0.22, width: w * 0.60, height: w * 0.44)
    let ring = lit.insetBy(dx: -w * 0.03, dy: -w * 0.03)
    ctx.addPath(CGPath(roundedRect: ring, cornerWidth: w * 0.08, cornerHeight: w * 0.08, transform: nil))
    ctx.setFillColor(coral); ctx.fillPath()
    ctx.addPath(CGPath(roundedRect: lit, cornerWidth: w * 0.055, cornerHeight: w * 0.055, transform: nil))
    ctx.setFillColor(NSColor(srgbRed: 0.99, green: 0.96, blue: 0.93, alpha: 1).cgColor); ctx.fillPath()

    let wave = CGMutablePath()
    let left = lit.minX + lit.width * 0.16, right = lit.maxX - lit.width * 0.16
    for i in 0...120 {
        let t = CGFloat(i) / 120
        let p = CGPoint(x: left + (right - left) * t, y: lit.midY + lit.height * 0.24 * sin(t * .pi) * sin(t * .pi * 5))
        i == 0 ? wave.move(to: p) : wave.addLine(to: p)
    }
    ctx.addPath(wave)
    ctx.setStrokeColor(coral); ctx.setLineWidth(w * 0.04); ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.strokePath()
    return true
}

let png = NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: "icon1024.png"))
