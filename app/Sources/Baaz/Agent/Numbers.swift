// "#7" in a step stands for a place: control number 7 in the list that came with the model's screenshot.
// It becomes that place just before the step goes to the gate, which then looks at what is really there.

import CoreGraphics

enum Numbers {
    private static let pointing: Set<String> = ["click", "right", "middle", "double", "triple", "move", "mousedown", "mouseup", "drag", "scroll", "point", "mark", "arrow", "note"]

    static func read(_ argument: String) -> Int? {
        argument.first == "#" ? Int(argument.dropFirst().trimmingCharacters(in: .whitespaces)) : nil
    }

    /// "#275,478" is meant as a place: there is no such number, and a number stands alone.
    static func mended(_ step: Step, isKnown: (Int) -> Bool) -> Step {
        guard case .event(let name, let arguments, let holding) = step, ["click", "right", "double", "triple", "middle", "move"].contains(name), arguments.count == 2,
              let x = read(arguments[0]), !isKnown(x) || Double(arguments[1]) != nil, let y = read(arguments[1]).map(Double.init) ?? Double(arguments[1]) else { return step }
        return .event(name, ["\(x)", "\(y)"], holding)
    }

    /// The step with a made-up place for each number, to see whether the rest of it is right.
    static func checked(_ step: Step) -> Step { replaced(step) { _ in ["0", "0"] } ?? step }

    static func has(_ step: Step) -> Bool { numbers(in: step).isEmpty == false }

    static func numbers(in step: Step) -> [Int] {
        guard case .event(let name, let arguments, _) = step, pointing.contains(name) else { return [] }
        return arguments.prefix(name == "note" ? 1 : arguments.count).compactMap(read)
    }

    /// Nil when one of them has no place.
    static func replaced(_ step: Step, _ place: (Int) -> [String]?) -> Step? {
        guard case .event(let name, let arguments, let holding) = step, has(step) else { return step }
        var written: [String] = []
        for (index, argument) in arguments.enumerated() {
            guard name != "note" || index == 0, let number = read(argument) else { written.append(argument); continue }
            guard let there = place(number) else { return nil }
            written += there
        }
        return .event(name, written, holding)
    }
}
