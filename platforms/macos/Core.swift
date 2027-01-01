import Foundation

struct Gate {
  private(set) var target: Int?
  private var origin = 0, start = 0.0
  mutating func stage(_ i: Intent, current: Int, total: Int, now: Double) {
    target = nil
    origin = current
    start = now
    var n: Int
    switch i {
    case .step(let d), .review(let d, _): n = current + d
    case .page(let p): n = p
    default: return
    }
    if n > 0 && n <= total && n != current { target = n }
  }
  mutating func take(current: Int, now: Double) -> Int? {
    defer { target = nil }
    return current == origin && now >= start && now - start < 30 ? target : nil
  }
}
enum Intent: Equatable {
  case find(String)
  case step(Int)
  case review(Int, String)
  case page(Int)
  case stop
}
func norm(_ s: String) -> String {
  s.folding(
    options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
}
func parse(_ input: String) -> Intent? {
  guard input.count <= 180, !input.contains(where: { $0.isNewline }) else { return nil }
  let raw = input.trimmingCharacters(in: .whitespaces)
  if let colon = raw.firstIndex(of: ":"),
    case .step(let direction) = simple(String(raw[..<colon])),
    case .find(let label) = simple(String(raw[raw.index(after: colon)...])) {
    return .review(direction, label)
  }
  return simple(raw)
}
private func simple(_ input: String) -> Intent? {
  let raw = input.trimmingCharacters(in: .whitespaces)
  let t = norm(raw)
  switch t {
  case "stop", "alto", "para": return .stop
  case "next page", "pagina siguiente", "siguiente pagina": return .step(1)
  case "previous page", "pagina anterior": return .step(-1)
  default: break
  }
  for p in ["show me ", "find ", "where is ", "busca ", "muestrame ", "donde esta "]
  where t.hasPrefix(p) {
    let q = String(raw.dropFirst(p.count)).trimmingCharacters(in: .whitespaces)
    return q.isEmpty ? nil : .find(q)
  }
  for p in ["page ", "pagina "] where t.hasPrefix(p) {
    if let n = Int(t.dropFirst(p.count)), (1...100000).contains(n) { return .page(n) }
  }
  return nil
}