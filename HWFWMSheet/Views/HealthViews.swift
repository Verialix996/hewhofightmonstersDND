import SwiftUI

struct HPBarView: View {
    let hp: Int
    var size: Font = .title2

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<PlayerCharacter.maxHP, id: \.self) { index in
                Image(systemName: index < hp ? "heart.fill" : "heart")
                    .foregroundStyle(index < hp ? Color.red : Color.secondary)
            }
            Text("\(hp)/\(PlayerCharacter.maxHP)")
                .monospacedDigit()
                .padding(.leading, 4)
        }
        .font(size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Health \(hp) of \(PlayerCharacter.maxHP)")
    }
}

/// Roll against damage: failing costs 1 HP (regular) or 2 HP (ability).
struct DamageCheckView: View {
    @Binding var character: PlayerCharacter
    let onResult: (RollResult) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var attribute: Attribute = .recovery
    @State private var dc = 10
    @State private var kind: DamageKind = .regular
    @State private var result: RollResult?

    var body: some View {
        NavigationStack {
            Form {
                Section { HPBarView(hp: character.hp) }

                Section("Check") {
                    Picker("Stat", selection: $attribute) {
                        ForEach(Attribute.allCases) { a in
                            Text(character.statSummary(a)).tag(a)
                        }
                    }
                    Stepper("DC \(dc)", value: $dc, in: 1...99)
                    Picker("Damage from", selection: $kind) {
                        ForEach(DamageKind.allCases) { k in Text(k.label).tag(k) }
                    }
                    .pickerStyle(.segmented)
                    if RollEngine.isAutoPass(stat: character.stat(attribute), dc: dc) {
                        Text("The die's average beats this DC, so it's an automatic pass.")
                            .font(.footnote)
                            .foregroundStyle(.blue)
                    }
                }

                Section {
                    Button {
                        let r = RollEngine.damageCheck(&character, attribute: attribute, dc: dc, kind: kind)
                        result = r
                        onResult(r)
                    } label: {
                        Label("Roll Damage Check", systemImage: "dice")
                    }
                    .disabled(character.hp == 0)
                }

                if let result {
                    Section("Result") { RollSummaryView(result: result) }
                }
            }
            .navigationTitle("Damage Check")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Out-of-combat recovery: each pass restores 1 HP and allows another roll.
struct RecoveryView: View {
    @Binding var character: PlayerCharacter
    let onResult: (RollResult) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var attribute: Attribute = .recovery
    @State private var dc = 10
    @State private var results: [RollResult] = []

    private var canRoll: Bool {
        RollEngine.canKeepRecovering(character, after: results.last)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section { HPBarView(hp: character.hp) }

                Section {
                    Picker("Stat", selection: $attribute) {
                        ForEach(Attribute.allCases) { a in
                            Text(character.statSummary(a)).tag(a)
                        }
                    }
                    Stepper("DC \(dc)", value: $dc, in: 1...99)
                } header: {
                    Text("Recovery check")
                } footer: {
                    Text("Use the DC the GM gives you. The stat and DC are locked once you start rolling.")
                }
                .disabled(!results.isEmpty)

                Section {
                    Button {
                        let r = RollEngine.recoveryRoll(&character, attribute: attribute, dc: dc)
                        results.append(r)
                        onResult(r)
                    } label: {
                        Label(results.isEmpty ? "Roll Recovery" : "Roll Again", systemImage: "dice")
                    }
                    .disabled(!canRoll)

                    if !canRoll {
                        Text(endMessage)
                            .foregroundStyle(character.hp >= PlayerCharacter.maxHP ? Color.green : Color.secondary)
                    }
                }

                if !results.isEmpty {
                    Section("Rolls") {
                        ForEach(Array(results.reversed())) { r in
                            RollSummaryView(result: r, compact: true)
                        }
                    }
                }
            }
            .navigationTitle("Recovery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var endMessage: String {
        if character.inCombat { return "You can't roll recovery during combat." }
        if character.hp >= PlayerCharacter.maxHP { return "Fully recovered!" }
        return "Failed the DC - recovery is over."
    }
}
