import AppKit
import ScreenCaptureKit

struct WindowInfo {
  let id: CGWindowID
  let pid: pid_t
  let name: String
  let layer: Int
  let rect: CGRect
}

func windows(includeOwn: Bool = false) -> [WindowInfo] {
  let list =
    CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0)
    as? [[String: Any]] ?? []
  return list.compactMap { item in
    guard let pid = item["kCGWindowOwnerPID"] as? pid_t, includeOwn || pid != getpid(),
      let id = item["kCGWindowNumber"] as? CGWindowID,
      let layer = item["kCGWindowLayer"] as? Int,
      let bounds = item["kCGWindowBounds"] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: bounds),
      (item["kCGWindowAlpha"] as? Double ?? 1) > 0
    else { return nil }
    return WindowInfo(
      id: id, pid: pid, name: item["kCGWindowOwnerName"] as? String ?? "App", layer: layer,
      rect: rect)
  }
}

func pick(_ list: [WindowInfo], at p: CGPoint, floating: Bool) -> WindowInfo? {
  list.first { (floating || $0.layer == 0) && $0.rect.contains(p) }
}

struct Target {
  let window: WindowInfo
  let rect: CGRect
  let label: String
  let refine: Bool
}

func inspect(_ w: WindowInfo, _ p: CGPoint) -> Target {
  func fallback(_ why: String) -> Target {
    Target(window: w, rect: w.rect, label: "Entire window · " + why, refine: true)
  }
  guard AXIsProcessTrusted() else { return fallback("Accessibility off") }
  let app = AXUIElementCreateApplication(w.pid)
  AXUIElementSetMessagingTimeout(app, 0.08)
  var hit: AXUIElement?
  guard AXUIElementCopyElementAtPosition(app, Float(p.x), Float(p.y), &hit) == .success,
    let element = hit
  else { return fallback("No accessible element") }
  func attr(_ key: String) -> CFTypeRef? {
    var v: CFTypeRef?
    AXUIElementCopyAttributeValue(element, key as CFString, &v)
    return v
  }
  var origin = CGPoint.zero
  var size = CGSize.zero
  guard let pos = attr("AXPosition"), let dim = attr("AXSize"),
    CFGetTypeID(pos) == AXValueGetTypeID(), CFGetTypeID(dim) == AXValueGetTypeID(),
    AXValueGetValue(pos as! AXValue, .cgPoint, &origin),
    AXValueGetValue(dim as! AXValue, .cgSize, &size)
  else { return fallback("Element bounds unavailable") }
  let rect = CGRect(origin: origin, size: size).intersection(w.rect)
  guard rect.contains(p) else { return fallback("Element outside target") }
  let role = attr("AXRole") as? String ?? "AX"
  let secure = attr("AXSubrole") as? String == "AXSecureTextField"
  let text =
    secure
    ? nil
    : ["AXTitle", "AXDescription", "AXValue", "AXURL"].lazy.compactMap {
      attr($0) as? String
    }.first { !$0.isEmpty }
  return Target(
    window: w, rect: rect, label: role + " " + (secure ? "•••" : String((text ?? "").prefix(54))),
    refine: !secure && text == nil)
}

// Coordinates in image pixels, top left origin. Reject isolated glyph edges.
func cell(_ image: CGImage, at point: CGPoint) -> CGRect? {
  let w = image.width
  let h = image.height
  let x = Int(point.x)
  let y = Int(point.y)
  guard x >= 6, y >= 6, x < w - 6, y < h - 6, w * h <= 32_000_000,
    let ctx = CGContext(
      data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
    let data = ctx.data?.assumingMemoryBound(to: UInt8.self)
  else { return nil }
  ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
  func edge(_ horizontal: Bool, _ step: Int, across: Range<Int>) -> Int? {
    let start = horizontal ? x : y
    let length = horizontal ? w : h
    for i in stride(from: start + step, to: step > 0 ? length : -1, by: step) {
      var votes = 0
      for j in across {
        let a = 4 * (horizontal ? j * w + i : i * w + j)
        let b = a - step * 4 * (horizontal ? 1 : w)
        if (0..<3).contains(where: { abs(Int(data[a + $0]) - Int(data[b + $0])) >= 22 }) {
          votes += 1
        }
      }
      if votes * 4 >= across.count * 3 { return i }
    }
    return nil
  }
  let stripe = x - 6..<x + 7
  guard let top = edge(false, -1, across: stripe), let bottom = edge(false, 1, across: stripe),
    bottom - top >= 14
  else { return nil }
  let vertical = top + 2..<bottom - 1
  guard let l = edge(true, -1, across: vertical), let r = edge(true, 1, across: vertical),
    r - l >= 14,
    let t = edge(false, -1, across: l + 2..<r - 1), let b = edge(false, 1, across: l + 2..<r - 1),
    r - l >= 14, b - t >= 14, (r - l) * (b - t) * 4 <= w * h
  else { return nil }
  return CGRect(x: l, y: t, width: r - l, height: b - t)
}

func pixels(_ rect: CGRect, in bounds: CGRect, image: CGImage) -> CGRect {
  let sx = CGFloat(image.width) / bounds.width
  let sy = CGFloat(image.height) / bounds.height
  return CGRect(
    x: (rect.minX - bounds.minX) * sx, y: (rect.minY - bounds.minY) * sy,
    width: rect.width * sx, height: rect.height * sy
  ).integral
}

enum Failure: LocalizedError {
  case missing, permission, crop
  var errorDescription: String? {
    switch self {
    case .missing: return "The target moved or is unavailable. Select it again."
    case .permission: return "Allow Screen Recording, then restart ScreenSelect."
    case .crop: return "Could not crop the selected area."
    }
  }
}

@MainActor func capture(_ target: Target, display: CGDirectDisplayID, composite: Bool) async throws
  -> CGImage
{
  guard CGPreflightScreenCaptureAccess() else { throw Failure.permission }
  let content = try await SCShareableContent.excludingDesktopWindows(
    true, onScreenWindowsOnly: true)
  let filter: SCContentFilter
  let bounds: CGRect
  guard
    let window = content.windows.first(where: {
      $0.windowID == target.window.id && $0.owningApplication?.processID == target.window.pid
    }),
    window.frame.equalTo(target.window.rect)
  else { throw Failure.missing }
  if composite {
    guard let screen = content.displays.first(where: { $0.displayID == display }) else {
      throw Failure.missing
    }
    filter = SCContentFilter(
      display: screen,
      excludingWindows: content.windows.filter { $0.owningApplication?.processID == getpid() })
    bounds = screen.frame
  } else {
    filter = SCContentFilter(desktopIndependentWindow: window)
    bounds = window.frame
  }
  let config = SCStreamConfiguration()
  config.ignoreShadowsSingleWindow = true
  config.showsCursor = false
  config.width = Int(bounds.width * CGFloat(filter.pointPixelScale))
  config.height = Int(bounds.height * CGFloat(filter.pointPixelScale))
  let shot = try await SCScreenshotManager.captureImage(
    contentFilter: filter, configuration: config)
  guard let image = shot.cropping(to: pixels(target.rect, in: bounds, image: shot)) else {
    throw Failure.crop
  }
  return image
}
