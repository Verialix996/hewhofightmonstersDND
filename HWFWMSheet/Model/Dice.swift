import Foundation

/// The die a stat rolls. Chosen manually by the player.
enum Die: Int, Codable, CaseIterable, Identifiable {
    case d8 = 8, d10 = 10, d12 = 12, d20 = 20

    var id: Int { rawValue }
    var sides: Int { rawValue }
    var label: String { "d\(rawValue)" }
    /// Average of a single roll, e.g. d8 -> 4.5.
    var average: Double { Double(rawValue + 1) / 2 }
}

/// One attribute: the die it rolls plus a score that produces the modifier.
struct Stat: Codable, Equatable {
    var die: Die = .d8
    var score: Int = 10

    var modifier: Int { Stat.modifier(for: score) }

    /// Standard D&D modifier: floor((score - 10) / 2).
    static func modifier(for score: Int) -> Int {
        Int((Double(score - 10) / 2).rounded(.down))
    }
}

/// A plain dice expression such as "2d6+1", "d20" or "1d8-1".
/// Used for an ability's extra effect dice (these do not explode).
struct DiceExpression: Equatable, CustomStringConvertible {
    var count: Int
    var sides: Int
    var modifier: Int = 0

    var description: String {
        var text = "\(count)d\(sides)"
        if modifier != 0 { text += modifier.signedString }
        return text
    }
}

extension DiceExpression {
    init?(_ text: String) {
        let s = String(text.lowercased().filter { !$0.isWhitespace })
        guard let dIndex = s.firstIndex(of: "d") else { return nil }

        let countPart = s[s.startIndex..<dIndex]
        var sidesPart = s[s.index(after: dIndex)...]
        var mod = 0

        if let signIndex = sidesPart.firstIndex(where: { $0 == "+" || $0 == "-" }) {
            guard let m = Int(sidesPart[signIndex...]) else { return nil }
            mod = m
            sidesPart = sidesPart[sidesPart.startIndex..<signIndex]
        }

        let count: Int
        if countPart.isEmpty {
            count = 1
        } else {
            guard let c = Int(countPart) else { return nil }
            count = c
        }

        guard let sides = Int(sidesPart),
              (1...100).contains(count),
              (2...1000).contains(sides) else { return nil }

        self.init(count: count, sides: sides, modifier: mod)
    }
}

extension Int {
    /// "+3", "+0", "-1".
    var signedString: String { self >= 0 ? "+\(self)" : "\(self)" }
}
