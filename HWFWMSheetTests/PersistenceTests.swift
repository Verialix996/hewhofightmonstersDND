import XCTest
@testable import HWFWMSheet

final class PersistenceTests: XCTestCase {
    func testNewCharacterHasFixedSlots() {
        let character = PlayerCharacter()
        XCTAssertEqual(character.essences.count, 3)
        XCTAssertTrue(character.essences.allSatisfy { $0.abilities.count == 5 })
        XCTAssertEqual(character.confluence.abilities.count, 5)
        XCTAssertEqual(character.stats.count, 6)
        XCTAssertEqual(character.hp, 5)
    }

    func testCodableRoundTrip() throws {
        var character = PlayerCharacter()
        character.name = "Jason"
        character.stats[.cha] = Stat(die: .d12, score: 18)
        character.essences[0].name = "Dark"
        character.essences[0].linkedAttribute = .int
        character.essences[0].abilities[2] = Ability(name: "Cloak of Night", details: "Shadow form",
                                                     dice: "2d6", isHeal: false)
        character.confluence.name = "Doom"
        character.hp = 3

        let data = try JSONEncoder().encode(character)
        let decoded = try JSONDecoder().decode(PlayerCharacter.self, from: data)
        XCTAssertEqual(decoded, character)
    }

    func testStoreSavesAndReloads() throws {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "characters-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let store = CharacterStore(fileURL: url)
        store.addCharacter()
        store.characters[0].name = "Farrah"
        store.save()

        let reloaded = CharacterStore(fileURL: url)
        XCTAssertEqual(reloaded.characters.count, 1)
        XCTAssertEqual(reloaded.characters.first?.name, "Farrah")
    }
}
