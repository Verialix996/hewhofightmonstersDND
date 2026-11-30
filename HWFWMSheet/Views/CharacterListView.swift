import SwiftUI

struct CharacterListView: View {
    @EnvironmentObject private var store: CharacterStore

    var body: some View {
        NavigationStack {
            List {
                ForEach($store.characters) { $character in
                    NavigationLink {
                        CharacterSheetView(character: $character)
                    } label: {
                        CharacterRow(character: character)
                    }
                }
                .onDelete { store.delete(at: $0) }
            }
            .overlay {
                if store.characters.isEmpty {
                    ContentUnavailableView(
                        "No Characters",
                        systemImage: "person.crop.circle.badge.plus",
                        description: Text("Tap + to create your first character.")
                    )
                }
            }
            .navigationTitle("Characters")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !store.characters.isEmpty { EditButton() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            store.addCharacter()
                        } label: {
                            Label("New Character", systemImage: "person.badge.plus")
                        }
                        Section("Examples") {
                            ForEach(ExampleCharacters.all, id: \.name) { example in
                                Button(example.name) { store.addExample(example) }
                            }
                        }
                    } label: {
                        Label("Add Character", systemImage: "plus")
                    }
                }
            }
        }
    }
}

private struct CharacterRow: View {
    let character: PlayerCharacter

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(character.name.isEmpty ? "Unnamed" : character.name)
                .font(.headline)
            HStack {
                Text(character.rank)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                HPBarView(hp: character.hp, size: .caption)
            }
        }
        .padding(.vertical, 2)
    }
}
