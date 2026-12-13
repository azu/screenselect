import AppKit

// Render only synthetic samples. Never read the desktop or move the system pointer.
@MainActor enum Demo {
  static let canvas = CGRect(x: 0, y: 0, width: 960, height: 600)
  static func run() {
    picker.screen = canvas
    picker.overlay.frame = canvas
    for front in [false, true] {
      let r =
        front
        ? CGRect(x: 760, y: 158, width: 196, height: 292)
        : CGRect(x: 36, y: 34, width: 888, height: 456)
      let w = WindowInfo(
        id: front ? 2 : 1, pid: getpid(), name: front ? "Calculator" : "Calendar",
        layer: front ? 3 : 0, rect: r)
      picker.samples.insert((picker.home, w, fixture(front)), at: 0)
    }
    let count = CommandLine.arguments.contains("--smoke") ? 30 : 420
    for frame in 0..<count {
      autoreleasepool {
        let t = count == 30 ? Double(frame) * 0.46 : Double(frame) / 30
        drawFrame(t)
      }
    }
  }
  static func position(_ t: Double) -> CGPoint {
    let path: [(Double, CGFloat, CGFloat)] = [
      (0, 193, 261), (1.7, 193, 261), (2.4, 429, 261), (3.7, 429, 261),
      (4.5, 547, 321), (5.5, 547, 321),
    ]
    for (a, b) in zip(path, path.dropFirst()) where t <= b.0 {
      let p = (t - a.0) / (b.0 - a.0)
      let k = p * p * (3 - 2 * p)
      return CGPoint(x: a.1 + (b.1 - a.1) * k, y: a.2 + (b.2 - a.2) * k)
    }
    return CGPoint(x: 547, y: 321)
  }
  static func text(_ title: String, y: CGFloat, size: CGFloat, color: NSColor = .white) {
    let attrs: [NSAttributedString.Key: Any] = [
      .font: NSFont.systemFont(ofSize: size, weight: .semibold), .foregroundColor: color,
    ]
    let str = title as NSString
    str.draw(
      at: CGPoint(x: 480 - str.size(withAttributes: attrs).width / 2, y: y), withAttributes: attrs)
  }
  static func drawFrame(_ t: Double) {
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 1440, pixelsHigh: 900, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 1440 * 4, bitsPerPixel: 32)!
    NSGraphicsContext.saveGraphicsState()
    let gc = NSGraphicsContext(bitmapImageRep: bitmap)!.cgContext
    NSGraphicsContext.current = NSGraphicsContext(cgContext: gc, flipped: true)
    gc.translateBy(x: 0, y: 900)
    gc.scaleBy(x: 1.5, y: -1.5)
    NSGradient(
      starting: NSColor(srgbRed: 0.22, green: 0.38, blue: 0.62, alpha: 1),
      ending: NSColor(srgbRed: 0.07, green: 0.12, blue: 0.22, alpha: 1))!.draw(
        in: canvas, angle: 90)
    picker.point = position(t)
    picker.floating = t >= 7.7 && t < 10.1
    let k = min(1, max(0, (t - 5.3) / 0.8))
    let x = 760 - 250 * k * k * (3 - 2 * k)
    let calc = WindowInfo(
      id: 2, pid: getpid(), name: "Calculator", layer: 3,
      rect: CGRect(x: x, y: 158, width: 196, height: 292))
    picker.samples[0].1 = calc
    picker.resolve()
    if let hit = picker.target {
      picker.target = Target(
        window: hit.window, rect: hit.rect,
        label: picker.floating ? "Floating window" : hit.rect.width < 140 ? "Event" : "Week",
        refine: false)
    }
    func paint(_ img: CGImage, _ r: CGRect) {
      gc.saveGState()
      let border = NSBezierPath(roundedRect: r, xRadius: 14, yRadius: 14)
      gc.setShadow(
        offset: CGSize(width: 0, height: -6), blur: 26,
        color: NSColor.black.withAlphaComponent(0.34).cgColor)
      NSColor.white.setFill()
      border.fill()
      gc.setShadow(offset: .zero, blur: 0, color: nil)
      border.addClip()
      NSImage(cgImage: img, size: r.size).draw(
        in: r, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
      gc.restoreGState()
    }
    if t < 11.7 {
      for (_, w, img) in picker.samples.reversed() { paint(img, w.rect) }
      picker.overlay.drawHighlight(showHelp: false)
      gc.saveGState()
      gc.translateBy(x: picker.point.x, y: picker.point.y)
      let arrow = NSBezierPath()
      arrow.move(to: .zero)
      for p in [CGPoint(x: 7, y: 24), CGPoint(x: 11, y: 11), CGPoint(x: 24, y: 7)] {
        arrow.line(to: p)
      }
      arrow.close()
      NSColor.white.setStroke()
      arrow.lineWidth = 3
      arrow.stroke()
      NSColor.systemBlue.setFill()
      arrow.fill()
      gc.restoreGState()
    } else if let hit = picker.target,
      let crop = detail.cropping(to: pixels(hit.rect, in: hit.window.rect, image: detail))
    {
      text("ScreenSelect", y: 137, size: 21)
      paint(crop, CGRect(x: 290, y: 193, width: 380, height: 184))
      text("Calendar    /    Thursday, December 10", y: 404, size: 18)
    }
    let caption =
      t < 5.3
      ? "Point to an event"
      : t < 7.7
        ? "Select the event behind Calculator"
        : t < 10.1
          ? "Press Space to select Calculator"
          : t < 11.7 ? "Press Space again to return to Calendar" : "Capture just the event"
    text(caption, y: 525, size: 23)
    NSGraphicsContext.restoreGraphicsState()
    FileHandle.standardOutput.write(
      Data(bytes: bitmap.bitmapData!, count: bitmap.bytesPerRow * 900))
  }
}
