import XCTest
@testable import HWFWMSheet

final class AbilityDetailsTests: XCTestCase {
    func testParsesExampleFormat() {
        let parsed = ParsedDetails("ACTIVE / CONJURATION\n\nManifest firearms.\n\nProposed rules: One action.")
        XCTAssertEqual(parsed.type, "ACTIVE / CONJURATION")
        XCTAssertEqual(parsed.description, "Manifest firearms.")
        XCTAssertEqual(parsed.rules, "One action.")
    }

    func testFreeFormTextIsDescription() {
        let parsed = ParsedDetails("Deals fire damage to one target.")
        XCTAssertNil(parsed.type)
        XCTAssertEqual(parsed.description, "Deals fire damage to one target.")
        XCTAssertNil(parsed.rules)
    }

    func testSingleAllCapsLineIsNotTreatedAsType() {
        let parsed = ParsedDetails("FIREBALL")
        XCTAssertNil(parsed.type)
        XCTAssertEqual(parsed.description, "FIREBALL")
    }

    func testEmptyText() {
        let parsed = ParsedDetails("")
        XCTAssertNil(parsed.type)
        XCTAssertEqual(parsed.description, "")
        XCTAssertNil(parsed.rules)
    }

    func testEveryExampleAbilityHasTypeDescriptionAndRules() {
        let c = ExampleCharacters.timELess()
        for ability in (c.essences + [c.confluence]).flatMap(\.abilities) {
            let parsed = ParsedDetails(ability.details)
            XCTAssertNotNil(parsed.type, ability.name)
            XCTAssertFalse(parsed.description.isEmpty, ability.name)
            XCTAssertNotNil(parsed.rules, ability.name)
        }
    }
}
