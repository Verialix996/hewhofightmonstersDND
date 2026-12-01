import XCTest
@testable import HWFWMSheet

final class RollEngineTests: XCTestCase {
    // MARK: Exploding dice

    func testExplodesOnMaxAndSumsChain() {
        let roller = ScriptedRoller([6, 6, 2])
        let chain = RollEngine.explode(sides: 6, roll: roller.roll)
        XCTAssertEqual(chain, [6, 6, 2])
        XCTAssertEqual(chain.reduce(0, +), 14)
    }

    func testNoExplosionBelowMax() {
        XCTAssertEqual(RollEngine.explode(sides: 8, roll: ScriptedRoller([7]).roll), [7])
    }

    func testExplosionIsCapped() {
        let chain = RollEngine.explode(sides: 4) { _ in 4 }
        XCTAssertEqual(chain.count, RollEngine.maxExplosions)
    }

    // MARK: Checks and auto-pass

    func testAutoPassWhenAverageMeetsDC() {
        let stat = Stat(die: .d8, score: 12) // avg 4.5 + 1 = 5.5
        XCTAssertTrue(RollEngine.isAutoPass(stat: stat, dc: 5))
        XCTAssertFalse(RollEngine.isAutoPass(stat: stat, dc: 6))

        let result = RollEngine.check(label: "x", attribute: .power, stat: stat, dc: 5) { _ in
            XCTFail("auto-pass must not roll"); return 1
        }
        XCTAssertEqual(result.outcome, .autoPass)
        XCTAssertTrue(result.chain.isEmpty)
    }

    func testCheckRollsAndAddsModifierWhenNotAutoPass() {
        let stat = Stat(die: .d8, score: 12)
        let fail = RollEngine.check(label: "x", attribute: .power, stat: stat, dc: 6,
                                    roll: ScriptedRoller([3]).roll)
        XCTAssertEqual(fail.total, 4)
        XCTAssertEqual(fail.outcome, .fail)

        let pass = RollEngine.check(label: "x", attribute: .power, stat: stat, dc: 6,
                                    roll: ScriptedRoller([8, 2]).roll)
        XCTAssertEqual(pass.chain, [8, 2])
        XCTAssertEqual(pass.total, 11)
        XCTAssertTrue(pass.exploded)
        XCTAssertEqual(pass.outcome, .pass)
    }

    func testCheckWithoutDC() {
        let result = RollEngine.check(label: "x", attribute: .speed, stat: Stat(die: .d8, score: 8),
                                      dc: nil, roll: ScriptedRoller([5]).roll)
        XCTAssertEqual(result.total, 4)
        XCTAssertEqual(result.outcome, .noDC)
    }

    func testAbilityRollUsesLinkedStatAndExtraDice() {
        var character = PlayerCharacter()
        character.stats[.spirit] = Stat(die: .d10, score: 16) // +3
        var essence = Essence()
        essence.linkedAttribute = .spirit
        let ability = Ability(name: "Mend", dice: "1d4+1", isHeal: true)

        let result = RollEngine.abilityRoll(ability, essence: essence, character: character,
                                            dc: nil, roll: ScriptedRoller([7, 3]).roll)
        XCTAssertEqual(result.attribute, .spirit)
        XCTAssertEqual(result.total, 10)
        XCTAssertEqual(result.extraRolls, [3])
        XCTAssertEqual(result.extraTotal, 4)
        XCTAssertTrue(result.isHeal)
    }

    // MARK: Damage

    func testFailedDamageCheckCostsOneOrTwoHP() {
        var character = PlayerCharacter()
        character.stats[.recovery] = Stat(die: .d8, score: 10)

        _ = RollEngine.damageCheck(&character, attribute: .recovery, dc: 10, kind: .regular,
                                   roll: ScriptedRoller([2]).roll)
        XCTAssertEqual(character.hp, 4)

        _ = RollEngine.damageCheck(&character, attribute: .recovery, dc: 10, kind: .ability,
                                   roll: ScriptedRoller([2]).roll)
        XCTAssertEqual(character.hp, 2)
    }

    func testPassedDamageCheckCostsNothing() {
        var character = PlayerCharacter()
        character.stats[.recovery] = Stat(die: .d8, score: 10)
        let result = RollEngine.damageCheck(&character, attribute: .recovery, dc: 5, kind: .ability,
                                            roll: ScriptedRoller([5]).roll)
        XCTAssertEqual(result.outcome, .pass)
        XCTAssertEqual(character.hp, 5)
    }

    func testDamageNeverGoesBelowZero() {
        var character = PlayerCharacter()
        character.hp = 1
        _ = RollEngine.damageCheck(&character, attribute: .recovery, dc: 20, kind: .ability,
                                   roll: ScriptedRoller([1]).roll)
        XCTAssertEqual(character.hp, 0)
    }

    // MARK: Recovery

    func testRecoveryHealsOnePerPassUntilFull() {
        var character = PlayerCharacter()
        character.hp = 3
        character.stats[.recovery] = Stat(die: .d8, score: 10)

        var last: RollResult?
        XCTAssertTrue(RollEngine.canKeepRecovering(character, after: last))
        last = RollEngine.recoveryRoll(&character, attribute: .recovery, dc: 5, roll: ScriptedRoller([5]).roll)
        XCTAssertEqual(character.hp, 4)
        XCTAssertTrue(RollEngine.canKeepRecovering(character, after: last))
        last = RollEngine.recoveryRoll(&character, attribute: .recovery, dc: 5, roll: ScriptedRoller([5]).roll)
        XCTAssertEqual(character.hp, 5)
        XCTAssertFalse(RollEngine.canKeepRecovering(character, after: last))
    }

    func testRecoveryStopsOnFailure() {
        var character = PlayerCharacter()
        character.hp = 2
        let last = RollEngine.recoveryRoll(&character, attribute: .recovery, dc: 10, roll: ScriptedRoller([1]).roll)
        XCTAssertEqual(character.hp, 2)
        XCTAssertFalse(RollEngine.canKeepRecovering(character, after: last))
    }

    func testNoRecoveryInCombat() {
        var character = PlayerCharacter()
        character.hp = 2
        character.inCombat = true
        XCTAssertFalse(RollEngine.canKeepRecovering(character, after: nil))
    }

    func testHealIsClampedToMax() {
        var character = PlayerCharacter()
        character.hp = 4
        character.heal(3)
        XCTAssertEqual(character.hp, PlayerCharacter.maxHP)
    }
}
