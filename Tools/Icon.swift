import AppKit
import Foundation

let dir = URL(fileURLWithPath: "OPPO.iconset")
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
for n in [16, 32, 128, 256, 512] {
  for k in [1, 2] {
    let w = n * k
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: w, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let scale = CGFloat(w) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
    let rect = NSRect(x: 100, y: 100, width: 824, height: 824)
    let path = NSBezierPath(roundedRect: rect, xRadius: 196, yRadius: 196)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -20 * scale)
    shadow.shadowBlurRadius = 24 * scale
    shadow.set()
    NSColor.black.setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(
      starting: NSColor(srgbRed: 0.02, green: 0.77, blue: 0.63, alpha: 1),
      ending: NSColor(srgbRed: 0.01, green: 0.27, blue: 0.37, alpha: 1))!.draw(in: path, angle: -75)
    NSColor.white.withAlphaComponent(0.28).setStroke()
    path.lineWidth = 7
    path.stroke()
    func segment(_ points: [CGPoint], _ thickness: CGFloat) {
      let line = NSBezierPath()
      line.move(to: points[0])
      points.dropFirst().forEach { line.line(to: $0) }
      line.lineWidth = thickness
      line.lineCapStyle = .round
      line.lineJoinStyle = .round
      line.stroke()
    }
    NSColor.white.setStroke()
    NSColor.white.setFill()
    segment([CGPoint(x: 512, y: 283), CGPoint(x: 512, y: 747)], 58)
    segment([CGPoint(x: 512, y: 410), CGPoint(x: 345, y: 536), CGPoint(x: 345, y: 606)], 53)
    segment([CGPoint(x: 512, y: 497), CGPoint(x: 679, y: 620), CGPoint(x: 679, y: 673)], 53)
    let arrow = NSBezierPath()
    arrow.move(to: .init(x: 420, y: 689))
    arrow.line(to: .init(x: 512, y: 823))
    arrow.line(to: .init(x: 604, y: 689))
    arrow.close()
    arrow.fill()
    NSBezierPath(ovalIn: CGRect(x: 433, y: 208, width: 158, height: 158)).fill()
    NSBezierPath(
      roundedRect: CGRect(x: 616, y: 644, width: 126, height: 126), xRadius: 21, yRadius: 21
    ).fill()
    NSColor(srgbRed: 0.80, green: 1, blue: 0.52, alpha: 1).setFill()
    NSBezierPath(ovalIn: CGRect(x: 280, y: 554, width: 130, height: 130)).fill()
    NSGraphicsContext.restoreGraphicsState()
    let suffix = k == 2 ? "@2x" : ""
    try bitmap.representation(using: .png, properties: [:])!.write(
      to: dir.appendingPathComponent("icon_\(n)x\(n)\(suffix).png"))
  }
}
