import XCTest
@testable import HWFWMSheet

final class PersistenceTests: XCTestCase {
    func testNewCharacterHasFixedSlots() {
        let character = PlayerCharacter()
        XCTAssertEqual(character.essences.count, 3)
        XCTAssertTrue(character.essences.allSatisfy { $0.abilities.count == 5 })
        XCTAssertEqual(character.confluence.abilities.count, 5)
        XCTAssertEqual(character.stats.count, 4)
        XCTAssertEqual(character.hp, 5)
    }

    func testCodableRoundTrip() throws {
        var character = PlayerCharacter()
        character.name = "Jason"
        character.stats[.spirit] = Stat(die: .d12, score: 18)
        character.essences[0].name = "Dark"
        character.essences[0].linkedAttribute = .speed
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

        let store = CharacterStore(fileURL: url, seedExamples: false)
        store.addCharacter()
        store.characters[0].name = "Farrah"
        store.save()

        let reloaded = CharacterStore(fileURL: url)
        XCTAssertEqual(reloaded.characters.count, 1)
        XCTAssertEqual(reloaded.characters.first?.name, "Farrah")
    }

    func testFirstLaunchSeedsExampleButNotAfterDeletingIt() {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "characters-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let store = CharacterStore(fileURL: url)
        XCTAssertEqual(store.characters.map(\.name), ["Tim E. Less"])

        store.characters.removeAll()
        store.save()
        XCTAssertTrue(CharacterStore(fileURL: url).characters.isEmpty)
    }

    func testOldSaveOfTimGetsNewStats() throws {
        var old = ExampleCharacters.timELess()
        old.hp = 2
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as! [String: Any]
        json["stats"] = ["str": ["die": 8, "score": 13], "dex": ["die": 12, "score": 17]]
        var confluence = json["confluence"] as! [String: Any]
        confluence["linkedAttribute"] = "int"
        json["confluence"] = confluence

        let tim = try JSONDecoder().decode(PlayerCharacter.self,
                                           from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(tim.stats, ExampleCharacters.timELess().stats)
        XCTAssertEqual(tim.confluence.linkedAttribute, .spirit)
        XCTAssertEqual(tim.hp, 2)
    }

    func testTimELessMatchesSheet() {
        let tim = ExampleCharacters.timELess()
        XCTAssertEqual(tim.rank, "Diamond")
        XCTAssertEqual(Attribute.allCases.map { tim.stat($0).score }, [17, 15, 17, 17])
        XCTAssertEqual(tim.essences.map(\.linkedAttribute), [.power, .speed, .recovery])
        XCTAssertEqual(tim.confluence.linkedAttribute, .spirit)
        // Gun d12+3, Time d10+2, Split d8+3, Paradox d20+3
        XCTAssertEqual(tim.essences.map { tim.statSummary($0.linkedAttribute) },
                       ["PWR d12 +3", "SPD d10 +2", "REC d8 +3"])
        XCTAssertEqual(tim.statSummary(tim.confluence.linkedAttribute), "SPI d20 +3")
        XCTAssertTrue((tim.essences + [tim.confluence]).allSatisfy { essence in
            essence.abilities.count == Essence.abilityCount && essence.abilities.allSatisfy { !$0.name.isEmpty }
        })
        XCTAssertEqual(Set((tim.essences + [tim.confluence]).flatMap(\.abilities).filter(\.isHeal).map(\.name)),
                       ["Temporal Rewind", "Divide the Wound"])
    }
}
