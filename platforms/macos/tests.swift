import Foundation

@main struct Tests {
  static func main() {
    precondition(parse("Muéstrame Margen") == .find("Margen"))
    precondition(parse("show me Gross Profit") == .find("Gross Profit"))
    precondition(parse("enviar correo") == nil && parse("next page and pay") == nil)
    precondition(parse("página siguiente") == .step(1) && parse("previous page") == .step(-1))
    precondition(parse("página 3") == .page(3) && parse("page 0") == nil)
    precondition(parse("alto") == .stop)
    var gate = Gate()
    gate.stage(.step(1), current: 1, total: 4, now: 10)
    precondition(gate.take(current: 2, now: 11) == nil)
    gate.stage(.page(2), current: 1, total: 4, now: 10)
    precondition(gate.take(current: 1, now: 45) == nil)
    gate.stage(.step(1), current: 1, total: 4, now: 10)
    precondition(gate.take(current: 1, now: 11) == 2 && gate.take(current: 1, now: 11) == nil)
    gate.stage(.step(-1), current: 1, total: 4, now: 10)
    precondition(gate.target == nil)
    precondition(parse("next page: Find Margen") == .review(1, "Margen"))
    precondition(parse("Página anterior: Busca Cost") == .review(-1, "Cost"))
    precondition(parse("next page: stop") == nil && parse("page 5: find Cost") == nil)
    gate.stage(.review(1, "Cost"), current: 4, total: 4, now: 1)
    precondition(gate.target == nil)
    gate.stage(.review(-1, "Cost"), current: 4, total: 4, now: 1)
    precondition(gate.take(current: 4, now: 31) == nil)
    print("PASS bounded review commands")
    print("PASS drift expiry replay bounds")
    print("PASS bilingual commands + refusal")
  }
}