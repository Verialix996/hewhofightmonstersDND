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
    @State private var tab: SheetTab = .sheet
    /// Name, rank, notes, stat dice and essences are read-only until Edit is tapped.
    @State private var isEditing = false

    private static let historyLimit = 20

    private var activeDC: Int? { useDC ? dc : nil }

    var body: some View {
        Group {
            switch tab {
            case .sheet:
                sheetTab
            case .essence(let index):
                essenceTab(index)
            case .confluence:
                confluenceTab
            }
        }
        .safeAreaInset(edge: .top) {
            Picker("Section", selection: $tab) {
                Text("Sheet").tag(SheetTab.sheet)
                ForEach(character.essences.indices, id: \.self) { index in
                    Text(shortName(character.essences[index], fallback: "Ess. \(index + 1)"))
                        .tag(SheetTab.essence(index))
                }
                Text(shortName(character.confluence, fallback: "Confl.")).tag(SheetTab.confluence)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
        .navigationTitle(character.name.isEmpty ? "Character" : character.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(isEditing ? "Done" : "Edit") {
                    withAnimation { isEditing.toggle() }
                }
                .fontWeight(isEditing ? .semibold : .regular)
            }
        }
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

    private var sheetTab: some View {
        Form {
            Section {
                if isEditing {
                    TextField("Name", text: $character.name)
                    TextField("Rank (e.g. Iron)", text: $character.rank)
                    TextField("Notes", text: $character.notes, axis: .vertical)
                        .lineLimit(2...6)
                } else {
                    LabeledContent("Name", value: character.name.isEmpty ? "-" : character.name)
                    LabeledContent("Rank", value: character.rank.isEmpty ? "-" : character.rank)
                    if !character.notes.isEmpty {
                        Text(character.notes).textSelection(.enabled)
                    }
                }
            } header: {
                Text("Character")
            } footer: {
                if !isEditing {
                    Text("Tap Edit to change the name, rank, notes, stat dice and essences.")
                }
            }

            healthSection

            dcSection

            Section("Attributes") {
                AttributesGridView(character: $character, isEditing: isEditing) { attribute in
                    present(RollEngine.check(label: "\(attribute.fullName) check",
                                             attribute: attribute,
                                             stat: character.stat(attribute),
                                             dc: activeDC))
                }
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
    }

    private func essenceTab(_ index: Int) -> some View {
        Form {
            dcSection
            Section {
                EssenceCardView(
                    placeholder: "Essence \(index + 1)",
                    essence: $character.essences[index],
                    character: character,
                    isEditing: isEditing,
                    onRollEssence: {
                        rollEssence(character.essences[index], fallback: "Essence \(index + 1)")
                    },
                    onRollAbility: { ability in
                        rollAbility(ability, in: character.essences[index])
                    }
                )
            } header: {
                Text("Essence \(index + 1) \u{2022} HP \(character.hp)/\(PlayerCharacter.maxHP)")
            }
        }
        .id(SheetTab.essence(index))
    }

    private var confluenceTab: some View {
        Form {
            dcSection
            Section {
                EssenceCardView(
                    placeholder: "Confluence",
                    essence: $character.confluence,
                    character: character,
                    isEditing: isEditing,
                    onRollEssence: { rollEssence(character.confluence, fallback: "Confluence") },
                    onRollAbility: { ability in rollAbility(ability, in: character.confluence) }
                )
            } header: {
                Text("Confluence \u{2022} HP \(character.hp)/\(PlayerCharacter.maxHP)")
            }
        }
    }

    private var dcSection: some View {
        Section {
            Toggle("Roll against a DC", isOn: $useDC)
            if useDC {
                Stepper("DC \(dc)", value: $dc, in: 1...99)
            }
        } header: {
            Text("Rolls")
        } footer: {
            Text("A max roll explodes: roll again and add. If the die's average meets the DC, it's an automatic pass.")
        }
    }

    /// Segment label: the essence name without its "(Type)" suffix, e.g. "Gun (Power)" -> "Gun".
    private func shortName(_ essence: Essence, fallback: String) -> String {
        let base = essence.name.split(separator: "(").first?
            .trimmingCharacters(in: .whitespaces) ?? ""
        return base.isEmpty ? fallback : base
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

private enum SheetTab: Hashable {
    case sheet
    case essence(Int)
    case confluence
}
