import SwiftUI

struct CharacterSheetView: View {
    @Binding var character: PlayerCharacter
    @EnvironmentObject private var store: CharacterStore

    @State private var useDC = false
    @State private var dc = 10
    @State private var history: [RollResult] = []
    @State private var shownResult: RollResult?
    @State private var showDamage = false
    @State private var showRecovery = false

    private static let historyLimit = 20

    private var activeDC: Int? { useDC ? dc : nil }

    var body: some View {
        Form {
            Section("Character") {
                TextField("Name", text: $character.name)
                TextField("Rank (e.g. Iron)", text: $character.rank)
                TextField("Notes", text: $character.notes, axis: .vertical)
                    .lineLimit(2...6)
            }

            healthSection

            Section {
                Toggle("Roll against a DC", isOn: $useDC)
                if useDC {
                    Stepper("DC \(dc)", value: $dc, in: 1...99)
                }
            } header: {
                Text("Rolls")
            } footer: {
                Text("A max roll explodes: roll again and add. If the die's average plus the modifier meets the DC, it's an automatic pass.")
            }

            Section("Attributes") {
                AttributesGridView(character: $character) { attribute in
                    present(RollEngine.check(label: "\(attribute.fullName) check",
                                             attribute: attribute,
                                             stat: character.stat(attribute),
                                             dc: activeDC))
                }
            }

            ForEach(character.essences.indices, id: \.self) { index in
                Section("Essence \(index + 1)") {
                    EssenceCardView(
                        placeholder: "Essence \(index + 1)",
                        essence: $character.essences[index],
                        character: character,
                        onRollEssence: {
                            rollEssence(character.essences[index], fallback: "Essence \(index + 1)")
                        },
                        onRollAbility: { ability in
                            rollAbility(ability, in: character.essences[index])
                        }
                    )
                }
            }

            Section("Confluence") {
                EssenceCardView(
                    placeholder: "Confluence",
                    essence: $character.confluence,
                    character: character,
                    onRollEssence: { rollEssence(character.confluence, fallback: "Confluence") },
                    onRollAbility: { ability in rollAbility(ability, in: character.confluence) }
                )
            }

            if !history.isEmpty {
                Section("Recent Rolls") {
                    ForEach(history) { result in
                        RollSummaryView(result: result, compact: true)
                    }
                    Button("Clear History", role: .destructive) { history.removeAll() }
                }
            }
        }
        .navigationTitle(character.name.isEmpty ? "Character" : character.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shownResult) { result in
            RollResultView(result: result, ownerID: character.id)
                .environmentObject(store)
        }
        .sheet(isPresented: $showDamage) {
            DamageCheckView(character: $character, onResult: addToHistory)
        }
        .sheet(isPresented: $showRecovery) {
            RecoveryView(character: $character, onResult: addToHistory)
        }
    }

    private var healthSection: some View {
        Section {
            HPBarView(hp: character.hp)
            Toggle("In Combat", isOn: $character.inCombat)
            Button {
                showDamage = true
            } label: {
                Label("Damage Check", systemImage: "shield.lefthalf.filled")
            }
            Button {
                showRecovery = true
            } label: {
                Label("Recovery Check", systemImage: "bed.double")
            }
            .disabled(character.inCombat || character.hp >= PlayerCharacter.maxHP)
            Stepper("Manual HP adjust", value: $character.hp, in: 0...PlayerCharacter.maxHP)
        } header: {
            Text("Health")
        } footer: {
            Text(character.inCombat
                 ? "In combat, HP can only be restored by abilities marked Heals."
                 : "Out of combat, roll recovery against the GM's DC. Each pass restores 1 HP and lets you roll again.")
        }
    }

    private func rollEssence(_ essence: Essence, fallback: String) {
        let name = essence.name.isEmpty ? fallback : essence.name
        present(RollEngine.check(label: "\(name) check",
                                 attribute: essence.linkedAttribute,
                                 stat: character.stat(essence.linkedAttribute),
                                 dc: activeDC))
    }

    private func rollAbility(_ ability: Ability, in essence: Essence) {
        present(RollEngine.abilityRoll(ability, essence: essence, character: character, dc: activeDC))
    }

    private func present(_ result: RollResult) {
        addToHistory(result)
        shownResult = result
    }

    private func addToHistory(_ result: RollResult) {
        history.insert(result, at: 0)
        if history.count > Self.historyLimit {
            history.removeLast(history.count - Self.historyLimit)
        }
    }
}
