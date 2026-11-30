import XCTest
@testable import HWFWMSheet

final class DiceTests: XCTestCase {
    func testParsesValidExpressions() {
        XCTAssertEqual(DiceExpression("d20"), DiceExpression(count: 1, sides: 20))
        XCTAssertEqual(DiceExpression("2d6+1"), DiceExpression(count: 2, sides: 6, modifier: 1))
        XCTAssertEqual(DiceExpression("1d8-1"), DiceExpression(count: 1, sides: 8, modifier: -1))
        XCTAssertEqual(DiceExpression(" 3D4 + 2 "), DiceExpression(count: 3, sides: 4, modifier: 2))
    }

    func testRejectsInvalidExpressions() {
        for text in ["", "abc", "2d", "d", "0d6", "2d6+", "2d1", "-1d6", "2d6+1+2", "2x6"] {
            XCTAssertNil(DiceExpression(text), "expected nil for \"\(text)\"")
        }
    }

    func testDescription() {
        XCTAssertEqual(DiceExpression(count: 2, sides: 6, modifier: 1).description, "2d6+1")
        XCTAssertEqual(DiceExpression(count: 1, sides: 8, modifier: -1).description, "1d8-1")
        XCTAssertEqual(DiceExpression(count: 1, sides: 20).description, "1d20")
    }

    func testModifierTable() {
        let expected: [Int: Int] = [1: -5, 8: -1, 9: -1, 10: 0, 11: 0, 12: 1, 18: 4, 20: 5]
        for (score, mod) in expected {
            XCTAssertEqual(Stat.modifier(for: score), mod, "score \(score)")
        }
    }

    func testDieAverage() {
        XCTAssertEqual(Die.allCases.map(\.sides), [8, 10, 12, 20])
        XCTAssertEqual(Die.d10.average, 5.5)
        XCTAssertEqual(Die.d12.average, 6.5)
        XCTAssertEqual(Die.d8.average, 4.5)
        XCTAssertEqual(Die.d20.average, 10.5)
    }

    func testRollExpressionUsesInjectedRoller() {
        let roller = ScriptedRoller([4, 2])
        let result = RollEngine.rollExpression(DiceExpression(count: 2, sides: 6, modifier: 1),
                                               roll: roller.roll)
        XCTAssertEqual(result.rolls, [4, 2])
        XCTAssertEqual(result.total, 7)
    }

    func testSystemRollStaysInRange() {
        for _ in 0..<500 {
            XCTAssertTrue((1...6).contains(RollEngine.systemRoll(6)))
        }
    }
}

/// Returns scripted values in order; returns 1 once exhausted.
final class ScriptedRoller {
    private var values: [Int]
    init(_ values: [Int]) { self.values = values }
    func roll(_ sides: Int) -> Int { values.isEmpty ? 1 : values.removeFirst() }
}
