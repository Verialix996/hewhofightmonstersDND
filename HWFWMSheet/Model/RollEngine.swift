import Foundation

/// Rolls one die with the given number of sides, returning 1...sides.
/// Injectable so tests can script exact results.
typealias DieRoll = (Int) -> Int

enum RollOutcome: Equatable {
    case pass, fail, autoPass, noDC
}

struct RollResult: Identifiable, Equatable {
    let id = UUID()
    var label: String
    var attribute: Attribute
    var die: Die
    /// Every roll of the exploding die, e.g. [8, 8, 3]. Empty on an automatic pass.
    var chain: [Int]
    var modifier: Int
    var dc: Int?
    var outcome: RollOutcome
    var extraDice: String? = nil
    var extraRolls: [Int] = []
    var extraTotal: Int? = nil
    var isHeal = false
    var note: String? = nil
    var date = Date()

    var dieTotal: Int { chain.reduce(0, +) }
    var total: Int { dieTotal + modifier }
    var exploded: Bool { chain.count > 1 }
    var isSuccess: Bool { outcome == .pass || outcome == .autoPass }
}

enum RollEngine {
    static let systemRoll: DieRoll = { Int.random(in: 1...$0) }

    /// Safety cap so a broken roller can never loop forever.
    static let maxExplosions = 100

    /// Rolls a die; every max result is rolled again and added.
    static func explode(sides: Int, roll: DieRoll = RollEngine.systemRoll) -> [Int] {
        var chain: [Int] = []
        repeat {
            let value = roll(sides)
            chain.append(value)
            if value < sides { break }
        } while chain.count < maxExplosions
        return chain
    }

    /// If the die's average plus the modifier meets the DC, the check passes without rolling.
    static func isAutoPass(stat: Stat, dc: Int) -> Bool {
        stat.die.average + Double(stat.modifier) >= Double(dc)
    }

    /// A stat check: exploding stat die + stat modifier, optionally against a DC.
    static func check(
        label: String,
        attribute: Attribute,
        stat: Stat,
        dc: Int?,
        roll: DieRoll = RollEngine.systemRoll
    ) -> RollResult {
        if let dc, isAutoPass(stat: stat, dc: dc) {
            return RollResult(label: label, attribute: attribute, die: stat.die, chain: [],
                              modifier: stat.modifier, dc: dc, outcome: .autoPass)
        }
        let chain = explode(sides: stat.die.sides, roll: roll)
        let total = chain.reduce(0, +) + stat.modifier
        let outcome: RollOutcome
        if let dc {
            outcome = total >= dc ? .pass : .fail
        } else {
            outcome = .noDC
        }
        return RollResult(label: label, attribute: attribute, die: stat.die, chain: chain,
                          modifier: stat.modifier, dc: dc, outcome: outcome)
    }

    /// Rolls a plain (non-exploding) dice expression.
    static func rollExpression(_ expression: DiceExpression,
                               roll: DieRoll = RollEngine.systemRoll) -> (rolls: [Int], total: Int) {
        let rolls = (0..<expression.count).map { _ in roll(expression.sides) }
        return (rolls, rolls.reduce(0, +) + expression.modifier)
    }

    /// An essence/confluence ability: check with the linked stat, plus the ability's extra dice.
    static func abilityRoll(
        _ ability: Ability,
        essence: Essence,
        character: PlayerCharacter,
        dc: Int?,
        roll: DieRoll = RollEngine.systemRoll
    ) -> RollResult {
        let name = ability.name.isEmpty ? "Ability" : ability.name
        var result = check(label: name, attribute: essence.linkedAttribute,
                           stat: character.stat(essence.linkedAttribute), dc: dc, roll: roll)
        if let expression = DiceExpression(ability.dice) {
            let rolled = rollExpression(expression, roll: roll)
            result.extraDice = expression.description
            result.extraRolls = rolled.rolls
            result.extraTotal = rolled.total
        }
        result.isHeal = ability.isHeal
        return result
    }

    /// Roll against damage. Failing costs 1 HP (regular) or 2 HP (ability).
    static func damageCheck(
        _ character: inout PlayerCharacter,
        attribute: Attribute,
        dc: Int,
        kind: DamageKind,
        roll: DieRoll = RollEngine.systemRoll
    ) -> RollResult {
        var result = check(label: "Damage check", attribute: attribute,
                           stat: character.stat(attribute), dc: dc, roll: roll)
        if result.isSuccess {
            result.note = "Resisted - no damage"
        } else {
            let before = character.hp
            character.takeDamage(kind.hpLoss)
            result.note = "Lost \(before - character.hp) HP"
        }
        return result
    }

    /// One out-of-combat recovery roll. Each pass restores 1 HP.
    static func recoveryRoll(
        _ character: inout PlayerCharacter,
        attribute: Attribute,
        dc: Int,
        roll: DieRoll = RollEngine.systemRoll
    ) -> RollResult {
        var result = check(label: "Recovery", attribute: attribute,
                           stat: character.stat(attribute), dc: dc, roll: roll)
        if result.isSuccess {
            character.heal(1)
            result.note = "Recovered 1 HP"
        } else {
            result.note = "Recovery ended"
        }
        return result
    }

    /// Recovery continues while out of combat, below max HP, and the last roll passed.
    static func canKeepRecovering(_ character: PlayerCharacter, after last: RollResult?) -> Bool {
        guard !character.inCombat, character.hp < PlayerCharacter.maxHP else { return false }
        return last?.isSuccess ?? true
    }
}
