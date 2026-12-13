import AppKit

extension Demo {
  static let detail = fixture(false, scale: 5)
  static func fixture(_ calculator: Bool, scale: Int = 2) -> CGImage {
    let size = calculator ? CGSize(width: 196, height: 292) : CGSize(width: 888, height: 456)
    let image = NSImage(size: size, flipped: true) { rect in
      func color(_ rgb: Int) -> NSColor {
        NSColor(
          srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
          blue: CGFloat(rgb & 255) / 255, alpha: 1)
      }
      func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ rgb: Int, _ radius: Int = 0) {
        color(rgb).setFill()
        NSBezierPath(
          roundedRect: CGRect(x: x, y: y, width: w, height: h), xRadius: CGFloat(radius),
          yRadius: CGFloat(radius)
        ).fill()
      }
      func type(
        _ s: String, _ x: Int, _ y: Int, _ pt: CGFloat = 13, _ rgb: Int = 0x28282b,
        _ weight: NSFont.Weight = .regular, _ center: Bool = false
      ) {
        let attrs: [NSAttributedString.Key: Any] = [
          .font: NSFont.systemFont(ofSize: pt, weight: weight), .foregroundColor: color(rgb),
        ]
        let line = s as NSString
        line.draw(
          at: CGPoint(
            x: CGFloat(x) - (center ? line.size(withAttributes: attrs).width / 2 : 0), y: CGFloat(y)
          ), withAttributes: attrs)
      }
      color(calculator ? 0x303034 : 0xffffff).setFill()
      rect.fill()
      for (i, c) in [0xff6058, 0xffbe30, 0x29c941].enumerated() {
        box(15 + i * 18, 15, 12, 12, c, 6)
      }
      if calculator {
        type("1,280", 135, 27, 34, 0xffffff, .light, true)
        for (i, key) in [
          "AC", "±", "%", "÷", "7", "8", "9", "×", "4", "5", "6", "−", "1", "2", "3", "+", "⌫", "0",
          ".", "=",
        ].enumerated() {
          let x = 9 + i % 4 * 46
          let y = 72 + i / 4 * 43
          box(x, y, 40, 39, i % 4 == 3 ? 0xff9f0a : i < 4 ? 0x848488 : 0x535357, 19)
          type(key, x + 20, y + 8, 18, 0xffffff, .medium, true)
        }
      } else {
        type("December", 88, 9, 19, 0x202126, .bold)
        type("2026", 189, 9, 19, 0x202126, .light)
        box(310, 7, 268, 30, 0xf0f0f3, 10)
        box(378, 9, 64, 26, 0xffffff, 8)
        for (i, mode) in ["Day", "Week", "Month", "Year"].enumerated() {
          type(mode, 343 + i * 67, 14, 12, 0x202126, .medium, true)
        }
        box(748, 8, 121, 28, 0xf2f2f4, 12)
        type("‹", 765, 9, 18)
        type("Today", 791, 14, 12)
        type("›", 848, 9, 18)
        for (i, d) in ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"].enumerated() {
          let x = 62 + i * 118
          if i >= 5 { box(x, 50, 118, 406, 0xf8f8fa) }
          box(x, 85, 1, 371, 0xe2e3e6)
          type(d, x + 30, 56, 14, 0x57595f)
          if i == 2 { box(x + 62, 50, 30, 30, 0xff3b30, 15) }
          type(String(7 + i), x + 77, 54, 17, i == 2 ? 0xffffff : 0x232325, .medium, true)
        }
        box(0, 85, 888, 1, 0xe2e3e6)
        type("all-day", 11, 92, 12, 0x7a7c84)
        box(537, 89, 227, 20, 0xd8f4df, 5)
        type("Team offsite", 545, 91, 12, 0x216b39, .medium)
        for (i, hour) in ["9 AM", "10 AM", "11 AM", "Noon", "1 PM", "2 PM"].enumerated() {
          let y = 122 + i * 60
          type(hour, 12, y - 7, 12, 0x7b7e85)
          box(58, y, 830, 1, 0xe0e1e6)
        }
        func event(_ day: Int, _ slot: Int, _ title: String, _ time: String, _ theme: Int) {
          let palette = [
            (0xdcecff, 0x2574e9, 0x174f99), (0xece0fc, 0x9042d6, 0x6928a6),
            (0xffe8c9, 0xec8a17, 0x8f4b04), (0xd6f3e5, 0x26a666, 0x196346),
          ][theme]
          let x = 65 + day * 118
          let y = 125 + slot * 60
          box(x, y, 112, 54, palette.0, 5)
          box(x, y + 2, 3, 50, palette.1, 1)
          type(title, x + 8, y + 5, 12, palette.2, .semibold)
          type(time, x + 8, y + 22, 11, palette.2)
        }
        event(0, 1, "Kickoff", "10 – 11 AM", 0)
        event(0, 4, "Coffee", "1 – 2 PM", 2)
        event(1, 0, "Planning", "9 – 10 AM", 1)
        event(1, 2, "Design crit", "11 AM – Noon", 0)
        event(2, 1, "Launch review", "10 – 11 AM", 1)
        event(2, 3, "Lunch", "Noon – 1 PM", 2)
        event(3, 2, "Budget review", "11 AM – Noon", 0)
        event(3, 4, "Workshop", "1 – 2 PM", 1)
        event(4, 0, "Weekly recap", "9 – 10 AM", 0)
        event(4, 3, "Walk", "Noon – 1 PM", 3)
        event(5, 1, "Tennis", "10 – 11 AM", 3)
        event(6, 2, "Brunch", "11 AM – Noon", 2)
      }
      return true
    }
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale,
      pixelsHigh: Int(size.height) * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
      isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 32)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    image.draw(in: CGRect(origin: .zero, size: size))
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.cgImage!
  }
}
