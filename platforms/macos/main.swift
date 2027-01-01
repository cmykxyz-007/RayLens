import AppKit
import PDFKit
import ScreenCaptureKit
import UniformTypeIdentifiers
import Vision

let mint = NSColor(srgbRed: 0.29, green: 0.91, blue: 0.77, alpha: 1)
func sample() -> NSImage {
  let size = NSSize(width: 1040, height: 480)
  let im = NSImage(size: size)
  im.lockFocus()
  NSColor.white.setFill()
  NSRect(origin: .zero, size: size).fill()
  func line(_ s: String, _ x: Int, _ y: Int, _ pt: CGFloat) {
    (s as NSString).draw(
      at: NSPoint(x: x, y: y),
      withAttributes: [
        .font: NSFont.systemFont(ofSize: pt, weight: .medium), .foregroundColor: NSColor.black,
      ])
  }
  line("PRACTICE    /    EJEMPLO", 52, 389, 20)
  line("Quote review   •   Revisión de oferta", 52, 295, 43)
  line("Selling price", 52, 202, 28)
  line("Cost", 400, 202, 28)
  line("Margen", 730, 202, 28)
  line("USD$1,000.00", 52, 145, 34)
  line("USD$750.00", 400, 145, 34)
  line("25%", 730, 145, 34)
  line("Margin is profit divided by selling price, not cost.", 52, 52, 26)
  im.unlockFocus()
  return im
}
func locate(_ cg: CGImage, _ query: String) throws -> [CGRect] {
  let request = VNRecognizeTextRequest()
  request.recognitionLanguages = ["en-US", "es-ES"]
  request.recognitionLevel = .accurate
  try VNImageRequestHandler(cgImage: cg).perform([request])
  return (request.results ?? []).compactMap { row in
    guard let text = row.topCandidates(1).first,
      let r = text.string.range(of: query, options: [.caseInsensitive, .diacriticInsensitive])
    else { return nil }
    return (try? text.boundingBox(for: r))?.boundingBox ?? row.boundingBox
  }
}
class Chip: NSButton {
  override func draw(_ dirtyRect: NSRect) {
    let bg = isHighlighted ? NSColor.systemOrange : (isEnabled ? mint : NSColor.gray)
    bg.setFill()
    NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 3), xRadius: 10, yRadius: 10).fill()
    let t = NSAttributedString(
      string: title,
      attributes: [
        .font: NSFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: NSColor.black,
      ])
    t.draw(
      at: NSPoint(x: (bounds.width - t.size().width) / 2, y: (bounds.height - t.size().height) / 2))
  }
}
class Canvas: NSView {
  var image = sample()
  var hits = [CGRect]()
  override func draw(_ dirty: NSRect) {
    let k = min(bounds.width / image.size.width, bounds.height / image.size.height)
    let w = image.size.width * k
    let h = image.size.height * k
    let dest = CGRect(x: bounds.midX - w / 2, y: bounds.midY - h / 2, width: w, height: h)
    image.draw(in: dest)
    for hit in hits {
      let r = CGRect(
        x: dest.minX + w * hit.minX, y: dest.minY + h * hit.minY, width: w * hit.width,
        height: h * hit.height
      ).insetBy(dx: -5, dy: -5)
      let path = NSBezierPath(roundedRect: r, xRadius: 6, yRadius: 6)
      NSColor.systemOrange.withAlphaComponent(0.24).setFill()
      path.fill()
      NSColor.systemOrange.setStroke()
      path.lineWidth = 3
      path.stroke()
    }
  }
}
class Lens: NSObject, NSApplicationDelegate, SCContentSharingPickerObserver, NSTextFieldDelegate {
  let win = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 960, height: 680),
    styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
  let canvas = Canvas(frame: NSRect(x: 28, y: 154, width: 904, height: 424))
  let field = NSTextField(frame: NSRect(x: 28, y: 75, width: 520, height: 36))
  let note = NSTextField(labelWithString: "")
  let apply = Chip()
  let source = NSTextField(labelWithString: "")
  var doc: PDFDocument?, page = 1, gate = Gate(), epoch = 0, picking = false
  var now: Double { ProcessInfo.processInfo.systemUptime }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  func applicationDidFinishLaunching(_ notification: Notification) {
    setup()
    win.center()
    win.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }
  func setup() {
    win.title = "RayLens   /   Local guide"
    win.isReleasedWhenClosed = false
    win.appearance = NSAppearance(named: .darkAqua)
    win.backgroundColor = NSColor(srgbRed: 0.045, green: 0.09, blue: 0.14, alpha: 1)
    let root = win.contentView!
    func label(_ l: NSTextField, _ t: String, _ x: Int, _ y: Int, _ w: Int, _ pt: CGFloat) {
      l.frame = NSRect(x: x, y: y, width: w, height: 28)
      l.stringValue = t
      l.font = .systemFont(ofSize: pt, weight: .medium)
      l.textColor = mint
      root.addSubview(l)
    }
    label(NSTextField(labelWithString: ""), "RAYLENS     /     LOCAL", 28, 626, 300, 20)
    label(source, "Practice  •  Ejemplo", 28, 587, 880, 14)
    label(
      note, "Try ‘Muéstrame Margen’  •  Open a PDF for ‘next page’ or ‘página 3’.", 28, 23, 907, 15)
    func button(
      _ text: String, _ action: Selector, _ x: Int, _ y: Int, _ width: Int, _ b: NSButton = Chip()
    ) {
      b.title = text
      b.target = self
      b.action = action
      b.bezelStyle = .rounded
      b.controlSize = .large
      b.frame = NSRect(x: x, y: y, width: width, height: 38)
      root.addSubview(b)
    }
    button("Practice", #selector(reset), 467, 620, 115)
    button("Open PDF / image", #selector(load), 585, 620, 176)
    button("Pick window…", #selector(pick), 764, 620, 170)
    root.addSubview(canvas)
    field.font = .systemFont(ofSize: 19)
    field.placeholderString = "Find …  /  Busca …"
    field.stringValue = "Muéstrame Margen"
    field.target = self
    field.action = #selector(go)
    field.delegate = self
    root.addSubview(field)
    button("Review ↵", #selector(go), 555, 74, 120)
    button("Apply once", #selector(commit), 677, 74, 135, apply)
    apply.isEnabled = false
    button("Stop ⎋", #selector(stop), 815, 74, 118)
    let menu = NSMenu()
    NSApp.mainMenu = menu
    for title in ["RayLens", "Edit"] {
      let m = NSMenu(title: title)
      menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = m
      if title == "RayLens" {
        m.addItem(
          withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
      } else {
        for (s, key) in [("Cut", "x"), ("Copy", "c"), ("Paste", "v"), ("SelectAll", "a")] {
          m.addItem(
            withTitle: s,
            action: NSSelectorFromString(s.prefix(1).lowercased() + s.dropFirst() + ":"),
            keyEquivalent: key)
        }
      }
    }
    NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
      if e.keyCode == 53 && self?.win.isKeyWindow == true {
        self?.stop()
        return nil
      }
      return e
    }
    SCContentSharingPicker.shared.add(self)
  }
  func clear() {
    epoch += 1
    gate = Gate()
    apply.isEnabled = false
    canvas.hits = []
    canvas.needsDisplay = true
  }
  func controlTextDidChange(_ obj: Notification) {
    clear()
    note.stringValue = "Ready  •  Enter to review  /  Intro para revisar"
  }
  @objc func stop() {
    clear()
    picking = false
    SCContentSharingPicker.shared.isActive = false
    note.stringValue = "Stopped  •  Detenido. Practice clears the snapshot."
  }
  @objc func reset() {
    stop()
    doc = nil
    canvas.image = sample()
    source.stringValue = "Practice  •  Ejemplo"
    field.stringValue = "Muéstrame Margen"
    note.stringValue = "Press Return to locate Margen."
  }
  func show(_ n: Int) -> Bool {
    guard let d = doc, let p = d.page(at: n - 1) else { return false }
    canvas.image = p.thumbnail(of: NSSize(width: 2400, height: 2400), for: .cropBox)
    page = d.index(for: p) + 1
    source.stringValue = "PDF    /    Page \(page) of \(d.pageCount)"
    canvas.needsDisplay = true
    return page == n
  }
  @objc func load() {
    stop()
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.pdf, .png, .jpeg, .tiff, .heic]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    if url.pathExtension.lowercased() == "pdf" {
      if let d = PDFDocument(url: url), !d.isLocked, d.pageCount > 0 {
        doc = d
        if show(1) {
          note.stringValue = "PDF ready  •  Search this page or preview a page change."
          return
        }
      }
    } else if let i = NSImage(contentsOf: url), i.isValid {
      doc = nil
      canvas.image = i
      source.stringValue = "Local image"
      canvas.needsDisplay = true
      note.stringValue = "Find a label  /  Busca una etiqueta"
      return
    }
    reset()
    note.stringValue = "Cannot read file  /  Archivo no disponible"
  }
  @objc func go() {
    clear()
    guard !picking, let intent = parse(field.stringValue) else {
      note.stringValue = "Use Find, Busca, Next page or Página 2. No action taken."
      return
    }
    switch intent {
    case .stop: stop()
    case .find(let q):
      guard let cg = canvas.image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        note.stringValue = "Image unavailable"
        return
      }
      let id = epoch
      note.stringValue = "Reading locally…  /  Lectura local…"
      DispatchQueue.global(qos: .userInitiated).async {
        let result = try? locate(cg, q)
        DispatchQueue.main.async {
          guard self.epoch == id else { return }
          self.canvas.hits = result ?? []
          self.canvas.needsDisplay = true
          self.note.stringValue =
            result.map {
              "Guide  •  Matching lines: \($0.count)  /  Coincidencias: \($0.count)  •  No clicks"
            } ?? "OCR failed"
        }
      }
    default:
      gate.stage(intent, current: page, total: doc?.pageCount ?? 0, now: now)
      guard let t = gate.target else {
        note.stringValue = "Open a PDF and choose a different valid page."
        return
      }
      apply.isEnabled = true
      note.stringValue =
        "Preview only   /   PDF   \(page) → \(t)   •   Apply once within 30 seconds."
      let id = epoch
      DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
        if self.epoch == id {
          self.clear()
          self.note.stringValue = "Expired  /  Venció"
        }
      }
    }
  }
  @objc func commit() {
    let target = gate.take(current: page, now: now)
    clear()
    guard let t = target, show(t) else {
      note.stringValue = "Blocked  /  No valid preview"
      return
    }
    note.stringValue = "Verified  •  Page \(page)  /  Página \(page)"
  }
  @objc func pick() {
    stop()
    picking = true
    let picker = SCContentSharingPicker.shared
    var c = SCContentSharingPickerConfiguration()
    c.allowedPickerModes = [.singleWindow]
    picker.defaultConfiguration = c
    picker.isActive = true
    note.stringValue = "Choose one non-sensitive window for a still image."
    picker.present()
  }
  func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
    DispatchQueue.main.async { if self.picking { self.stop() } }
  }
  func contentSharingPickerStartDidFailWithError(_ error: Error) {
    DispatchQueue.main.async {
      self.stop()
      self.note.stringValue = "Picker unavailable"
    }
  }
  func contentSharingPicker(
    _ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?
  ) {
    DispatchQueue.main.async {
      guard self.picking else { return }
      let id = self.epoch
      let c = SCStreamConfiguration()
      c.showsCursor = false
      let size = filter.contentRect.size
      let scale = min(CGFloat(filter.pointPixelScale), 3200 / max(1, size.width, size.height))
      c.width = max(1, Int(size.width * scale))
      c.height = max(1, Int(size.height * scale))
      SCScreenshotManager.captureImage(contentFilter: filter, configuration: c) { image, _ in
        DispatchQueue.main.async {
          guard self.picking else { return }
          self.stop()
          guard self.epoch == id + 1, let cg = image else {
            self.note.stringValue = "Snapshot unavailable"
            return
          }
          self.doc = nil
          self.canvas.image = NSImage(cgImage: cg, size: .zero)
          self.canvas.needsDisplay = true
          self.source.stringValue = "Window snapshot   /   Not live"
          self.note.stringValue = "Find a label  /  Busca una etiqueta"
        }
      }
    }
  }
}
let app = NSApplication.shared
let args = CommandLine.arguments
if args.dropFirst().first == "--locate" {
  app.setActivationPolicy(.prohibited)
  guard args.count == 4, !args[3].isEmpty, let image = NSImage(contentsOfFile: args[2]),
    let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
  else { exit(2) }
  do {
    let boxes = try locate(cg, args[3]).map { [$0.minX, 1 - $0.maxY, $0.width, $0.height] }
    FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: boxes))
    print("")
    exit(0)
  } catch { exit(3) }
}
let lens = Lens()
if CommandLine.arguments.contains("--verify") {
  app.setActivationPolicy(.prohibited)
  lens.setup()
  let cg = lens.canvas.image.cgImage(forProposedRect: nil, context: nil, hints: nil)!
  precondition(cg.width > 0)
  lens.go()
  let deadline = Date().addingTimeInterval(60)
  while lens.canvas.hits.isEmpty && Date() < deadline {
    _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
  }
  guard let hit = lens.canvas.hits.first, hit.midX > 0.65 else {
    print("Guide failed", lens.note.stringValue, lens.canvas.hits)
    exit(1)
  }
  print("PASS Vision practice Margen", hit)
  let root = lens.win.contentView!
  let rep = root.bitmapImageRepForCachingDisplay(in: root.bounds)!
  root.cacheDisplay(in: root.bounds, to: rep)
  try rep.representation(using: .png, properties: [:])!.write(
    to: URL(fileURLWithPath: "Preview.png"))
  let d = PDFDocument()
  for i in 0...1 { d.insert(PDFPage(image: sample())!, at: i) }
  lens.doc = d
  precondition(lens.show(1))
  lens.field.stringValue = "página siguiente"
  lens.go()
  precondition(lens.page == 1 && lens.apply.isEnabled)
  lens.apply.performClick(nil)
  precondition(lens.page == 2 && !lens.apply.isEnabled)
  lens.field.stringValue = "previous page"
  lens.go()
  lens.stop()
  lens.commit()
  precondition(lens.page == 2)
  print("PASS PDF preview, button, readback and stop")
} else {
  app.setActivationPolicy(.regular)
  app.delegate = lens
  app.run()
}
