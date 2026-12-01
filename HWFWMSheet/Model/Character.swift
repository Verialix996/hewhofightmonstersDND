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
    var linkedAttribute: Attribute = .power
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

    /// e.g. "PWR d8 +2"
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

// MARK: - Tolerant decoding
// Saves from before the Power/Speed/Spirit/Recovery attributes use keys like "str" or "dex".
// Unknown attributes are dropped (stats fall back to defaults) instead of failing the whole load.

extension Essence {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        linkedAttribute = (try? c.decode(Attribute.self, forKey: .linkedAttribute)) ?? .power
        abilities = try c.decode([Ability].self, forKey: .abilities)
    }
}

extension PlayerCharacter {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        rank = try c.decode(String.self, forKey: .rank)
        notes = try c.decode(String.self, forKey: .notes)
        let rawStats = try c.decodeIfPresent([String: Stat].self, forKey: .stats) ?? [:]
        stats = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, rawStats[$0.rawValue] ?? Stat()) })
        hp = try c.decode(Int.self, forKey: .hp)
        inCombat = try c.decode(Bool.self, forKey: .inCombat)
        essences = try c.decode([Essence].self, forKey: .essences)
        confluence = try c.decode(Essence.self, forKey: .confluence)

        // An old save of a built-in example (e.g. Tim E. Less): take its new stats and links.
        let isLegacy = rawStats.keys.contains { Attribute(rawValue: $0) == nil }
        if isLegacy, let example = ExampleCharacters.all.first(where: { $0.name == name }) {
            adoptStats(from: example)
        }
    }

    /// Copies stats and each essence's linked attribute from another character.
    mutating func adoptStats(from other: PlayerCharacter) {
        stats = other.stats
        for i in essences.indices where i < other.essences.count {
            essences[i].linkedAttribute = other.essences[i].linkedAttribute
        }
        confluence.linkedAttribute = other.confluence.linkedAttribute
    }
}
