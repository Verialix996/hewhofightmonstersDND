import Combine
import Foundation
import SwiftUI

/// Holds all characters and persists them as JSON in the app's Documents folder.
final class CharacterStore: ObservableObject {
    @Published var characters: [PlayerCharacter] = []

    let fileURL: URL
    private var autosave: AnyCancellable?

    static var defaultFileURL: URL {
        URL.documentsDirectory.appending(path: "characters.json")
    }

    /// - Parameter seedExamples: on first launch (no save file yet), start with the example characters.
    init(fileURL: URL = CharacterStore.defaultFileURL, seedExamples: Bool = true) {
        self.fileURL = fileURL
        if seedExamples && !FileManager.default.fileExists(atPath: fileURL.path) {
            characters = ExampleCharacters.all
            save()
        } else {
            load()
        }
        autosave = $characters
            .dropFirst()
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.save() }
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        do {
            characters = try JSONDecoder().decode([PlayerCharacter].self, from: data)
        } catch {
            // Keep the unreadable file so a later save can't silently destroy it.
            let backup = fileURL.deletingPathExtension().appendingPathExtension("backup.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.copyItem(at: fileURL, to: backup)
            print("CharacterStore: failed to decode, backed up to \(backup.path): \(error)")
        }
    }

    func save() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(characters).write(to: fileURL, options: .atomic)
        } catch {
            print("CharacterStore: failed to save: \(error)")
        }
    }

    @discardableResult
    func addCharacter() -> PlayerCharacter {
        let character = PlayerCharacter()
        characters.append(character)
        return character
    }

    func addExample(_ character: PlayerCharacter) {
        characters.append(character)
    }

    func delete(at offsets: IndexSet) {
        characters.remove(atOffsets: offsets)
    }
}
