import AppKit
import PDFKit
import ScreenCaptureKit
import UniformTypeIdentifiers
import Vision

let mint = NSColor(srgbRed: 0.29, green: 0.91, blue: 0.77, alpha: 1)
func sample(marginX: Int = 730, marginY: Int = 202) -> NSImage {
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
  line("Margen", marginX, marginY, 28)
  line("USD$1,000.00", 52, 145, 34)
  line("USD$750.00", 400, 145, 34)
  line("25%", 730, 145, 34)
  line("Margin is profit divided by selling price, not cost.", 52, 52, 26)
  im.unlockFocus()
  return im
}
func locate(_ cg: CGImage, _ query: String, _ request: VNRecognizeTextRequest = VNRecognizeTextRequest()) throws -> [CGRect] {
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
// One observer per presentation: delayed picker callbacks cannot authorize a new session.
final class Selection: NSObject, SCContentSharingPickerObserver {
  var finish: ((SCContentFilter?) -> Void)?
  func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) {
    DispatchQueue.main.async { self.finish?(nil) }
  }
  func contentSharingPickerStartDidFailWithError(_ error: Error) {
    DispatchQueue.main.async { self.finish?(nil) }
  }
  func contentSharingPicker(_ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter,
                            for stream: SCStream?) {
    DispatchQueue.main.async { self.finish?(stream == nil ? filter : nil) }
  }
}

typealias FrameFeed = (@escaping (CGImage?) -> Void) -> Void
class Lens: NSObject, NSApplicationDelegate, NSWindowDelegate, NSTextFieldDelegate {
  let win = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 960, height: 680),
    styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
  let canvas = Canvas(frame: NSRect(x: 28, y: 154, width: 904, height: 424))
  let field = NSTextField(frame: NSRect(x: 28, y: 75, width: 520, height: 36))
  let note = NSTextField(labelWithString: "")
  let apply = Chip(), toggle = Chip(), practice = Chip(), openFile = Chip(), liveButton = Chip()
  let review = Chip(), halt = Chip(), brand = NSTextField(labelWithString: "")
  var fullFrames: [(NSView, NSRect)] = []
  @objc func floatWindow() {
    let compact = win.level != .floating
    let anchor = NSPoint(x: win.frame.minX, y: win.frame.maxY)
    win.level = compact ? .floating : .normal
    toggle.title = compact ? "Expand" : "Float"
    win.setContentSize(compact ? NSSize(width: 540, height: 438) : NSSize(width: 960, height: 680))
    win.setFrameTopLeftPoint(anchor)
    if let screen = win.screen { win.setFrame(win.constrainFrameRect(win.frame, to: screen), display: true) }
    brand.isHidden = compact
    if compact {
      func place(_ view: NSView, _ x: Int, _ y: Int, _ width: Int, _ height: Int = 38) {
        view.frame = NSRect(x: x, y: y, width: width, height: height)
      }
      place(toggle, 10, 394, 90)
      place(practice, 100, 394, 90)
      place(openFile, 190, 394, 160)
      place(liveButton, 350, 394, 180)
      place(source, 12, 366, 516, 24)
      place(canvas, 12, 155, 516, 208)
      place(field, 12, 113, 516, 36)
      place(review, 10, 70, 170)
      place(apply, 180, 70, 180)
      place(halt, 360, 70, 170)
      place(note, 12, 6, 516, 60)
    } else {
      for (view, rect) in fullFrames { view.frame = rect }
    }
    canvas.needsDisplay = true
  }
  let source = NSTextField(labelWithString: "")
  var doc: PDFDocument?, page = 1, gate = Gate(), epoch = 0
  var selection: Selection?
  var feed: FrameFeed?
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
    label(brand, "RAYLENS     /     LOCAL", 28, 626, 300, 20)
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
    note.maximumNumberOfLines = 3
    note.lineBreakMode = .byWordWrapping
    button("Float", #selector(floatWindow), 345, 620, 120, toggle)
    button("Practice", #selector(reset), 467, 620, 115, practice)
    button("Open PDF / image", #selector(load), 585, 620, 176, openFile)
    button("Live window…", #selector(pick), 764, 620, 170, liveButton)
    root.addSubview(canvas)
    field.font = .systemFont(ofSize: 19)
    field.placeholderString = "Find …  /  Busca …"
    field.stringValue = "Muéstrame Margen"
    field.target = self
    field.action = #selector(go)
    field.delegate = self
    root.addSubview(field)
    button("Review ↵", #selector(go), 555, 74, 120, review)
    button("Apply once", #selector(commit), 677, 74, 135, apply)
    apply.isEnabled = false
    button("Stop ⎋", #selector(stop), 815, 74, 118, halt)
    fullFrames = root.subviews.map { ($0, $0.frame) }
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
    win.delegate = self
  }
  var request: VNRecognizeTextRequest?
  var staged: (document: PDFDocument, command: String, query: String?)?
  let reader = DispatchQueue(label: "org.raylens.vision", qos: .userInitiated)
  func scan(_ cg: CGImage, _ query: String, completion: @escaping ([CGRect]?) -> Void) {
    let id = epoch
    let job = VNRecognizeTextRequest()
    request = job
    reader.async {
      let result = try? locate(cg, query, job)
      DispatchQueue.main.async {
        guard self.epoch == id, self.request === job else { return }
        self.request = nil
        completion(result)
      }
    }
  }
  func windowWillClose(_ notification: Notification) { stop() }
  func windowWillMiniaturize(_ notification: Notification) { stop() }
  func applicationWillHide(_ notification: Notification) { stop() }
  func applicationWillTerminate(_ notification: Notification) { stop() }
  func clear(keepingPicker: Bool = false) {
    if !keepingPicker, let observer = selection {
      observer.finish = nil
      selection = nil
      SCContentSharingPicker.shared.remove(observer)
      SCContentSharingPicker.shared.isActive = false
    }
    if feed != nil {
      feed = nil
      review.isEnabled = true
      canvas.isHidden = false
      canvas.image = sample()
      source.stringValue = "Practice  •  Ejemplo"
    }
    request?.cancel()
    request = nil
    staged = nil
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
    note.stringValue = "Stopped  •  Detenido."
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
          note.stringValue = "PDF ready  •  Try “next page: Find Margen”. Repeat Review + Apply for each page."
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
    if feed != nil {
      if parse(field.stringValue) == .stop { stop() }
      return
    }
    clear()
    guard let intent = parse(field.stringValue) else {
      note.stringValue = "Use Find, Busca, Next page or Página 2. No action taken."
      return
    }
    switch intent {
    case .stop: stop()
    case .find(let q):
      find(q)
    default:
      gate.stage(intent, current: page, total: doc?.pageCount ?? 0, now: now)
      guard let t = gate.target else {
        note.stringValue = "Open a PDF and choose a different valid page."
        return
      }
      guard let document = doc else { return }
      var query: String?
      if case .review(_, let q) = intent { query = q }
      staged = (document, field.stringValue, query)
      apply.isEnabled = true
      note.stringValue =
        "Preview only   /   PDF   \(page) → \(t) • Apply once (30 s)" + (query.map { " • Find “\($0)”" } ?? "")
      let id = epoch
      DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
        if self.epoch == id {
          self.clear()
          self.note.stringValue = "Expired  /  Venció"
        }
      }
    }
  }
  func find(_ q: String, prefix: String = "") {
    guard let cg = canvas.image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
      note.stringValue = prefix + "Image unavailable"
      return
    }
    note.stringValue = prefix + "Reading locally…"
    scan(cg, q) { result in
      self.canvas.hits = result ?? []
      self.canvas.needsDisplay = true
      self.note.stringValue = prefix + (result.map {
        "Matching lines: \($0.count)  /  Coincidencias: \($0.count)  •  No clicks"
      } ?? "OCR failed")
    }
  }
  @objc func commit() {
    let plan = staged
    let target = gate.take(current: page, now: now)
    clear()
    guard let plan = plan, plan.document === doc, plan.command == field.stringValue, let t = target, show(t) else {
      note.stringValue = "Blocked  /  No valid preview"
      return
    }
    note.stringValue = "Verified  •  Page \(page)  /  Página \(page)"
    if let query = plan.query { find(query, prefix: note.stringValue + " • ") }
  }
  @objc func pick() {
    stop()
    guard case .find(let query) = parse(field.stringValue) else {
      note.stringValue = "Enter Find + label, then choose Live window…"
      return
    }
    let picker = SCContentSharingPicker.shared
    var config = SCContentSharingPickerConfiguration()
    config.allowedPickerModes = [.singleWindow]
    config.allowsChangingSelectedContent = false
    if let bundle = Bundle.main.bundleIdentifier { config.excludedBundleIDs = [bundle] }
    let observer = Selection()
    selection = observer
    observer.finish = { [weak self, weak observer] filter in
      guard let self = self, let observer = observer, self.selection === observer else { return }
      guard let filter = filter, filter.style == .window else {
        self.stop()
        self.note.stringValue = "Window selection cancelled or unavailable."
        return
      }
      // A subsequent picker change ends this session rather than switching windows.
      observer.finish = { [weak self] _ in self?.stop() }
      self.beginGuide(query) { deliver in
        let size = filter.contentRect.size
        guard size.width > 0, size.height > 0 else { deliver(nil); return }
        let scale = min(CGFloat(filter.pointPixelScale), 2560 / max(size.width, size.height))
        let c = SCStreamConfiguration()
        c.showsCursor = false
        c.width = max(1, Int(size.width * scale))
        c.height = max(1, Int(size.height * scale))
        SCScreenshotManager.captureImage(contentFilter: filter, configuration: c) { image, error in
          DispatchQueue.main.async { deliver(error == nil ? image : nil) }
        }
      }
    }
    picker.add(observer)
    picker.defaultConfiguration = config
    picker.isActive = true
    note.stringValue = "Choose one non-sensitive window. Local updates until Stop."
    picker.present()
  }

  func beginGuide(_ query: String, from frames: @escaping FrameFeed) {
    clear(keepingPicker: true)
    doc = nil
    feed = frames
    review.isEnabled = false
    canvas.isHidden = true
    canvas.image = sample()
    source.stringValue = "LIVE • One window • Local Vision • Stop to clear"
    note.stringValue = "Waiting for first frame…"
    if win.level != .floating { floatWindow() }
    refresh(query, epoch, 1)
  }

  // Pull only after the previous recognition completes; never queue a backlog of images.
  func refresh(_ query: String, _ id: Int, _ number: Int) {
    guard epoch == id, let frames = feed else { return }
    let timeout = DispatchWorkItem { [weak self] in
      guard let self = self, self.epoch == id else { return }
      self.stop()
      self.note.stringValue = "Window guide timed out. Pick again."
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 60, execute: timeout)
    frames { [weak self] image in
      guard let self = self, self.epoch == id else { return }
      guard let image = image else {
        self.stop()
        self.note.stringValue = "Window unavailable. Pick again."
        return
      }
      self.scan(image, query) { [self] result in
        timeout.cancel()
        guard let hits = result else {
          self.stop()
          self.note.stringValue = "Vision unavailable. Guide stopped."
          return
        }
        self.canvas.image = NSImage(cgImage: image, size: .zero)
        self.canvas.isHidden = false
        self.canvas.hits = hits
        self.canvas.needsDisplay = true
        self.note.stringValue = "Update \(number) • Matches: \(hits.count) • Preview only • Editing stops live mode"
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
          self?.refresh(query, id, number + 1)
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
  func waitFor(_ condition: () -> Bool) {
    let until = Date().addingTimeInterval(60)
    while !condition() && Date() < until {
      _ = RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
    }
    precondition(condition(), lens.note.stringValue)
  }
  lens.field.stringValue = "previous page: Find Cost"
  lens.go()
  lens.field.stringValue = "previous page: Find Margen"
  lens.commit()
  precondition(lens.page == 2 && !lens.apply.isEnabled)
  lens.go()
  precondition(lens.page == 2 && lens.apply.isEnabled && lens.note.stringValue.contains("Margen"))
  lens.apply.performClick(nil)
  waitFor { lens.page == 1 && !lens.canvas.hits.isEmpty }
  precondition(lens.note.stringValue.contains("Verified") && !lens.apply.isEnabled)
  lens.go()
  precondition(!lens.apply.isEnabled && lens.page == 1)
  print("PASS confirmed PDF step + Vision readback + boundary")
  let toggle = root.subviews.compactMap { $0 as? Chip }.first { $0.title == "Float" }
  precondition(toggle != nil)
  toggle?.performClick(nil)
  precondition(lens.win.level == .floating && root.bounds.width <= 560)
  precondition(root.subviews.allSatisfy { $0.isHidden || root.bounds.contains($0.frame) })
  toggle?.performClick(nil)
  precondition(lens.win.level == .normal && root.bounds.width == 960)
  print("PASS compact floating companion and restore")
  lens.reset()
  let moved = sample(marginX: 120, marginY: 248).cgImage(forProposedRect: nil, context: nil, hints: nil)!
  var reads = 0
  var late: ((CGImage?) -> Void)?
  lens.beginGuide("Margen") { deliver in
    reads += 1
    if reads == 1 { deliver(cg) }
    else if reads == 2 { deliver(moved) }
    else { late = deliver }
  }
  waitFor { (lens.canvas.hits.first?.midX ?? 0) > 0.65 }
  waitFor { (lens.canvas.hits.first?.midX ?? 1) < 0.4 }
  waitFor { late != nil }
  let compact = root.bitmapImageRepForCachingDisplay(in: root.bounds)!
  root.cacheDisplay(in: root.bounds, to: compact)
  precondition(compact.pixelsWide >= 540 && !lens.canvas.isHidden && lens.win.level == .floating)
  lens.review.performClick(nil)
  precondition(lens.feed != nil && !lens.canvas.hits.isEmpty)
  lens.halt.performClick(nil)
  late?(cg)
  RunLoop.current.run(until: Date().addingTimeInterval(1.3))
  precondition(reads == 3 && lens.canvas.hits.isEmpty && lens.request == nil && lens.feed == nil)
  precondition(lens.source.stringValue.contains("Practice"))
  lens.beginGuide("Margen") { $0(cg) }
  waitFor { lens.request != nil }
  lens.controlTextDidChange(Notification(name: NSText.didChangeNotification))
  precondition(lens.request == nil && lens.feed == nil && lens.canvas.hits.isEmpty)
  lens.beginGuide("Margen") { $0(nil) }
  waitFor { lens.feed == nil }
  precondition(lens.canvas.hits.isEmpty)
  print("PASS moving synthetic guide, Stop, stale delivery, edit cancellation and lost source")
} else {
  app.setActivationPolicy(.regular)
  app.delegate = lens
  app.run()
}