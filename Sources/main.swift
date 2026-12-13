import AppKit

@MainActor func label(_ text: String, size: CGFloat = 14, bold: Bool = false) -> NSTextField {
  let field = NSTextField(labelWithString: text)
  field.font = .systemFont(ofSize: size, weight: bold ? .semibold : .regular)
  field.lineBreakMode = .byTruncatingTail
  return field
}

final class Panel: NSPanel {
  override var canBecomeKey: Bool { true }
  override func keyDown(with event: NSEvent) {
    if event.keyCode == 53 {
      picker.stop()
    } else if event.keyCode == 49 && !event.isARepeat {
      picker.toggle()
    }
  }
}

@MainActor func flip(_ r: CGRect) -> CGRect {
  CGRect(x: r.minX, y: NSScreen.screens[0].frame.maxY - r.maxY, width: r.width, height: r.height)
}

final class Overlay: NSView {
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with event: NSEvent) {
    picker.update()
    picker.start = picker.point
  }
  override func mouseDragged(with event: NSEvent) { picker.update() }
  override func mouseUp(with event: NSEvent) {
    picker.update()
    picker.finish()
  }
  override func rightMouseDown(with event: NSEvent) { picker.stop() }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    drawHighlight()
  }
  func drawHighlight(showHelp: Bool = true) {
    let mask = NSBezierPath(rect: bounds)
    mask.windingRule = .evenOdd
    let focus = picker.target?.rect.offsetBy(dx: -picker.screen.minX, dy: -picker.screen.minY)
      .intersection(bounds)
    let outline = NSBezierPath()
    if let r = focus, !r.isEmpty {
      let inset = min(1.5, r.width / 4, r.height / 4)
      let radius = min(6, r.width / 4, r.height / 4)
      outline.appendRoundedRect(r.insetBy(dx: inset, dy: inset), xRadius: radius, yRadius: radius)
      mask.append(outline)
    }
    NSColor.black.withAlphaComponent(0.27).setFill()
    mask.fill()
    if let r = focus, !r.isEmpty, let target = picker.target {
      let blue = NSColor(srgbRed: 0.04, green: 0.48, blue: 1, alpha: 1)
      blue.withAlphaComponent(0.16).setFill()
      outline.fill()
      NSColor.white.withAlphaComponent(0.85).setStroke()
      outline.lineWidth = 5
      outline.stroke()
      blue.setStroke()
      outline.lineWidth = 3
      outline.stroke()
      let caption =
        ("  " + target.window.name + "   ·   " + String(target.label.prefix(40)))
        .replacingOccurrences(of: "\n", with: " ") as NSString
      let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.white,
      ]
      let width = min(caption.size(withAttributes: attrs).width + 18, bounds.width - 16)
      let x = min(max(8, r.minX), bounds.width - width - 8)
      let y = r.minY > 40 ? r.minY - 34 : min(bounds.height - 34, r.maxY + 6)
      let tag = NSRect(x: x, y: y, width: width, height: 27)
      NSColor(srgbRed: 0.03, green: 0.31, blue: 0.76, alpha: 0.98).setFill()
      NSBezierPath(roundedRect: tag, xRadius: 8, yRadius: 8).fill()
      caption.draw(in: tag.insetBy(dx: 3, dy: 5), withAttributes: attrs)
    }
    guard showHelp else { return }
    let mode = picker.floating ? "Include floating windows" : "Standard windows only"
    let desc =
      picker.target.map { "\($0.window.name)   L\($0.window.layer)   ·   \($0.label)" } ?? "No target"
    let box = NSRect(
      x: bounds.midX - min(400, bounds.midX - 12),
      y: picker.point.y - picker.screen.minY < 148 ? bounds.height - 104 : 36,
      width: min(800, bounds.width - 24),
      height: 62)
    NSColor(white: 0.09, alpha: 0.94).setFill()
    NSBezierPath(roundedRect: box, xRadius: 13, yRadius: 13).fill()
    for (i, line) in [
      "\(mode)    /    \(desc)", "Space  Toggle floating windows       Click  Capture       Drag  Select area       Esc  Cancel",
    ].enumerated() {
      (line as NSString).draw(
        in: NSRect(
          x: box.minX + 18, y: box.minY + 9 + CGFloat(i * 23), width: box.width - 36, height: 21),
        withAttributes: [
          .font: NSFont.systemFont(ofSize: i == 0 ? 15 : 13, weight: .medium),
          .foregroundColor: i == 0 ? NSColor.white : .lightGray,
        ])
    }
  }
}

func sampleImage(_ floating: Bool) -> CGImage {
  let size = floating ? NSSize(width: 230, height: 94) : NSSize(width: 640, height: 320)
  let image = NSImage(size: size, flipped: true) { rect in
    let navy = NSColor(red: 0.08, green: 0.14, blue: 0.25, alpha: 1)
    (floating ? navy : .white).setFill()
    rect.fill()
    func write(_ text: String, _ x: Int, _ y: Int, _ color: NSColor) {
      (text as NSString).draw(
        at: NSPoint(x: x, y: y),
        withAttributes: [
          .font: NSFont.systemFont(ofSize: 15, weight: .medium), .foregroundColor: color,
        ])
    }
    if floating {
      write("FLOATING   /   L3", 18, 17, .cyan)
      write("Press Space to switch", 18, 52, .white)
    } else {
      write("PROJECT     /     Weekly review", 20, 16, navy)
      let rows = [
        ["Team", "Mon", "Tue", "Wed"], ["Design", "Review", "Sync", "Draft"],
        ["Mobile", "Build", "32,000×", "Test"], ["Web", "Fix", "Demo", "Ship"],
        ["Data", "Plan", "Check", "Report"],
      ]
      for (i, row) in rows.enumerated() {
        for (j, title) in row.enumerated() {
          let x = 16 + j * 152
          let y = 50 + i * 50
          NSColor(white: 0.72, alpha: 1).setStroke()
          NSBezierPath(rect: CGRect(x: x, y: y, width: 152, height: 50)).stroke()
          write(title, x + 12, y + 15, navy)
        }
      }
    }
    return true
  }
  return image.cgImage(forProposedRect: nil, context: nil, hints: nil)!
}

@MainActor final class Picker: NSObject, NSApplicationDelegate, NSWindowDelegate {
  let home = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 700, height: 498),
    styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
  let overlay = Overlay()
  let panel = Panel(
    contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let preview = NSImageView()
  let result = label("In the demo, hover over the floating panel and press Space to switch targets.")
  let state = label("", size: 12)
  let composite = NSButton(checkboxWithTitle: "Include overlapping windows in screen captures", target: nil, action: nil)
  var samples: [(NSWindow, WindowInfo, CGImage)] = []
  var timer: Timer?
  var screen = CGRect.zero, point = CGPoint.zero
  var display: CGDirectDisplayID = 0
  var target: Target?
  var start: CGPoint?
  var floating = false
  var busy = false

  func applicationDidFinishLaunching(_ notification: Notification) {
    let menu = NSMenu()
    let item = menu.addItem(withTitle: "ScreenSelect", action: nil, keyEquivalent: "")
    item.submenu = NSMenu()
    item.submenu?.addItem(
      withTitle: "Quit ScreenSelect", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    NSApp.mainMenu = menu
    home.delegate = self
    home.title = "ScreenSelect"
    home.isReleasedWhenClosed = false
    home.center()
    let view = home.contentView!
    func place(_ v: NSView, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
      v.frame = NSRect(x: x, y: y, width: w, height: h)
      view.addSubview(v)
    }
    place(label("What would you like to capture?", size: 23, bold: true), 24, 440, 620, 36)
    place(label("Click to capture or drag to select an area. Press Space to toggle floating windows or Esc to cancel.", size: 13), 24, 411, 650, 23)
    func button(_ title: String, _ action: Selector, _ x: Int, _ y: Int, _ w: Int) {
      let b = NSButton(title: title, target: self, action: action)
      b.bezelStyle = .rounded
      place(b, x, y, w, 36)
    }
    button("Try Demo", #selector(demo), 18, 360, 150)
    button("Select on Screen", #selector(live), 170, 360, 144)
    place(composite, 330, 364, 365, 30)
    preview.imageScaling = .scaleProportionallyUpOrDown
    preview.wantsLayer = true
    preview.layer?.cornerRadius = 10
    preview.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.12).cgColor
    place(preview, 24, 112, 652, 236)
    place(result, 24, 73, 650, 32)
    result.maximumNumberOfLines = 2
    place(state, 24, 22, 281, 24)
    button("Allow Accessibility", #selector(access), 306, 17, 171)
    button("Allow Screen Recording", #selector(record), 478, 17, 202)
    panel.hidesOnDeactivate = false
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.level = .screenSaver
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.contentView = overlay
    home.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    permissions()
    if CommandLine.arguments.contains("--test") {
      Task {
        try? await Task.sleep(for: .milliseconds(200))
        await test()
      }
    }
  }
  // A selection panel is not a normal window. Hiding home must not terminate the app.
  func windowWillClose(_ notification: Notification) {
    if notification.object as? NSWindow === home { NSApp.terminate(nil) }
  }
  func applicationDidBecomeActive(_ notification: Notification) { permissions() }
  func permissions() {
    state.stringValue =
      "Accessibility  \(AXIsProcessTrusted() ? "On" : "Off")      Screen Recording  \(CGPreflightScreenCaptureAccess() ? "On" : "Off")"
  }
  @objc func access() {
    _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    permissions()
  }
  @objc func record() {
    _ = CGRequestScreenCaptureAccess()
    permissions()
  }
  @objc func demo() { begin(true) }
  @objc func live() { begin(false) }
  func begin(_ demo: Bool) {
    guard !busy, timer == nil,
      let s = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
    else { return }
    screen = flip(s.frame)
    display =
      (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as! NSNumber).uint32Value
    home.orderOut(nil)
    floating = false
    start = nil
    if demo {
      for front in [false, true] {
        let image = sampleImage(front)
        let r =
          front
          ? CGRect(x: screen.midX - 60, y: screen.midY - 36, width: 230, height: 94)
          : CGRect(x: screen.midX - 320, y: screen.midY - 160, width: 640, height: 320)
        let win = NSWindow(
          contentRect: flip(r), styleMask: .borderless, backing: .buffered, defer: false)
        win.level = front ? .floating : .normal
        win.contentView = NSImageView(image: NSImage(cgImage: image, size: r.size))
        win.orderFrontRegardless()
        let info = WindowInfo(
          id: CGWindowID(win.windowNumber), pid: getpid(), name: front ? "Panel" : "Table",
          layer: win.level.rawValue, rect: r)
        samples.insert((win, info, image), at: 0)
      }
    }
    panel.setFrame(s.frame, display: true)
    panel.makeKeyAndOrderFront(nil)
    update()
    timer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { _ in
      MainActor.assumeIsolated { picker.update() }
    }
  }
  func toggle() {
    floating.toggle()
    update()
  }
  func update() {
    let mouse = NSEvent.mouseLocation
    point = CGPoint(x: mouse.x, y: NSScreen.screens[0].frame.maxY - mouse.y)
    resolve()
    overlay.needsDisplay = true
  }
  func resolve() {
    let list = samples.isEmpty ? windows() : samples.map { $0.1 }
    let anchor = start ?? point
    guard let w = pick(list, at: anchor, floating: floating) else {
      target = nil
      return
    }
    let drag = CGRect(
      x: min(anchor.x, point.x), y: min(anchor.y, point.y), width: abs(anchor.x - point.x),
      height: abs(anchor.y - point.y))
    if drag.width > 4 && drag.height > 4 {
      let bounds = samples.isEmpty && composite.state == .on ? screen : w.rect.intersection(screen)
      target = Target(window: w, rect: drag.intersection(bounds), label: "Custom area", refine: false)
    } else if samples.isEmpty {
      let hit = inspect(w, anchor)
      target = Target(
        window: w, rect: hit.rect.intersection(screen), label: hit.label, refine: hit.refine)
    } else {
      if w.layer == 0, let image = samples.first(where: { $0.1.id == w.id })?.2 {
        let sx = CGFloat(image.width) / w.rect.width
        let sy = CGFloat(image.height) / w.rect.height
        let pixel = CGPoint(x: (anchor.x - w.rect.minX) * sx, y: (anchor.y - w.rect.minY) * sy)
        if let box = cell(image, at: pixel) {
          let rect = CGRect(
            x: w.rect.minX + box.minX / sx, y: w.rect.minY + box.minY / sy, width: box.width / sx,
            height: box.height / sy)
          target = Target(window: w, rect: rect, label: "Cell detected", refine: false)
          return
        }
      }
      target = Target(window: w, rect: w.rect, label: w.layer == 0 ? "Entire table" : "Floating panel", refine: false)
    }
  }
  func stop() {
    timer?.invalidate()
    timer = nil
    panel.orderOut(nil)
    samples.forEach { $0.0.orderOut(nil) }
    samples.removeAll()
    target = nil
    start = nil
    home.makeKeyAndOrderFront(nil)
    permissions()
  }
  func finish() {
    guard let hit = target else {
      start = nil
      return
    }
    let sample = samples.first { $0.1.id == hit.window.id }?.2
    let useScreen = sample == nil && composite.state == .on
    let click = start ?? point
    preview.image = nil
    busy = true
    timer?.invalidate()
    timer = nil
    panel.orderOut(nil)
    Task {
      defer {
        busy = false
        stop()
      }
      do {
        var image: CGImage
        if let sample {
          guard
            let cropped = sample.cropping(to: pixels(hit.rect, in: hit.window.rect, image: sample))
          else { throw Failure.crop }
          image = cropped
        } else {
          image = try await capture(hit, display: display, composite: useScreen)
        }
        var reason = hit.label
        let at = CGPoint(
          x: (click.x - hit.rect.minX) * CGFloat(image.width) / hit.rect.width,
          y: (click.y - hit.rect.minY) * CGFloat(image.height) / hit.rect.height)
        if hit.refine, let box = cell(image, at: at), let part = image.cropping(to: box) {
          image = part
          reason = "Cell detected in " + reason
        }
        preview.image = NSImage(cgImage: image, size: .zero)
        result.stringValue =
          "\(hit.window.name)   L\(hit.window.layer)   ·   \(useScreen ? "Composite" : "Single window")   ·   \(image.width) × \(image.height) px\n\(reason)"
      } catch { result.stringValue = hit.label + "\n" + error.localizedDescription }
    }
  }
  func check(_ success:Bool, line:Int = #line) {
    if !success {
      FileHandle.standardError.write(Data("FAIL: main.swift line \(line)\n".utf8))
      exit(1)
    }
  }
  func test() async {
    live()
    try? await Task.sleep(for: .milliseconds(750))
    check(panel.isVisible && panel.isKeyWindow && !home.isVisible && timer != nil)
    stop()
    check(home.isVisible && !panel.isVisible)
    print("PASS  live selection stayed open / cancel")
    demo()
    try? await Task.sleep(for: .milliseconds(280))
    point = CGPoint(x: screen.midX + 125, y: screen.midY + 14)
    resolve()
    check(target?.window.layer == 0)
    check(abs((target?.rect.width ?? 0) - 152) < 4)
    overlay.displayIfNeeded()
    func sampleWindows() -> [WindowInfo] {
      windows(includeOwn:true).filter { w in samples.contains { $0.1.id == w.id } }
    }
    var actual = sampleWindows()
    for _ in 0..<40 where actual.count < 2 {
      try? await Task.sleep(for:.milliseconds(50))
      actual = sampleWindows()
    }
    print("WindowServer layers:", actual.map { $0.layer })
    if actual.count < 2 {
      print("Visible windows",samples.map{$0.0.isVisible},"own ids",windows(includeOwn:true).filter{$0.pid == getpid()}.map{$0.id})
    }
    point = CGPoint(x: screen.midX + 125, y: screen.midY + 14)
    resolve()
    check(pick(actual, at: point, floating: false)?.id == samples[1].1.id)
    check(pick(actual, at: point, floating: true)?.id == samples[0].1.id)
    check(panel.isKeyWindow)
    let img = samples[1].2
    let scale = CGFloat(img.width) / 640
    let box = cell(img, at: CGPoint(x: 445 * scale, y: 174 * scale))

    check(
      box != nil && abs(box!.width / scale - 152) < 4 && abs(box!.height / scale - 50) < 4
        && abs(box!.minX / scale - 320) < 4 && abs(box!.minY / scale - 150) < 4)
    floating = true
    resolve()
    check(target?.window.layer == NSWindow.Level.floating.rawValue)
    start = point
    point.x += 20
    point.y += 20
    resolve()
    check(target?.rect.size == CGSize(width: 20, height: 20))
    stop()
    check(samples.isEmpty && !panel.isVisible && home.isVisible)
    Task {
      for front in [false, true] {
        demo()
        floating = front
        point = CGPoint(x: screen.midX + 125, y: screen.midY + 14)
        resolve()
        finish()
        while busy { await Task.yield() }
        check(preview.image != nil)
        check(result.stringValue.contains(front ? "Floating panel" : "Cell detected"))
        print(result.stringValue)
      }
      print("PASS  normal / floating / cell / drag / cancel / preview")
      NSApp.terminate(nil)
    }
  }
}

if CommandLine.arguments.contains("--test") {
  UserDefaults.standard.register(defaults:["NSQuitAlwaysKeepsWindows":false, "ApplePersistenceIgnoreState":true])
}
let app = NSApplication.shared
let picker = Picker()
#if DEMO
Demo.run()
#else
app.setActivationPolicy(.regular)
app.delegate = picker
app.run()
#endif
