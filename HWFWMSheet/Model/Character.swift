import Foundation

struct Ability: Codable, Identifiable, Equatable {
    var id = UUID()
    var name = ""
    var details = ""
    /// Optional extra effect dice, e.g. "2d6+1". Empty means none.
    var dice = ""
    /// Heal abilities are the only way to restore HP during combat.
    var isHeal = false
}

struct Essence: Codable, Identifiable, Equatable {
    static let abilityCount = 5

    var id = UUID()
    var name = ""
    var linkedAttribute: Attribute = .str
    var abilities: [Ability] = (0..<Essence.abilityCount).map { _ in Ability() }
}

/// Named PlayerCharacter to avoid clashing with Swift's built-in `Character` type.
struct PlayerCharacter: Codable, Identifiable, Equatable {
    static let maxHP = 5
    static let essenceCount = 3

    var id = UUID()
    var name = "New Character"
    var rank = "Iron"
    var notes = ""
    var stats: [Attribute: Stat] = Dictionary(
        uniqueKeysWithValues: Attribute.allCases.map { ($0, Stat()) }
    )
    var hp = PlayerCharacter.maxHP
    var inCombat = false
    var essences: [Essence] = (0..<PlayerCharacter.essenceCount).map { _ in Essence() }
    var confluence = Essence()

    func stat(_ attribute: Attribute) -> Stat { stats[attribute] ?? Stat() }

    func modifier(_ attribute: Attribute) -> Int { stat(attribute).modifier }

    /// e.g. "STR d8 +2"
    func statSummary(_ attribute: Attribute) -> String {
        "\(attribute.shortName) \(stat(attribute).die.label) \(modifier(attribute).signedString)"
    }

    mutating func takeDamage(_ amount: Int) {
        hp = max(0, hp - amount)
    }

    mutating func heal(_ amount: Int) {
        hp = min(PlayerCharacter.maxHP, hp + amount)
    }
}

enum DamageKind: String, CaseIterable, Identifiable {
    case regular, ability

    var id: String { rawValue }
    var hpLoss: Int { self == .regular ? 1 : 2 }
    var label: String { self == .regular ? "Regular (-1)" : "Ability (-2)" }
}
