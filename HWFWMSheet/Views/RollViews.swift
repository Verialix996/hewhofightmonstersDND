import SwiftUI

/// Full-screen sheet shown after a roll. Heal abilities can apply HP here.
struct RollResultView: View {
    let result: RollResult
    let ownerID: PlayerCharacter.ID

    @EnvironmentObject private var store: CharacterStore
    @Environment(\.dismiss) private var dismiss

    @State private var healTarget: PlayerCharacter.ID?
    @State private var healAmount = 1
    @State private var healMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 8) {
                        if result.outcome == .autoPass {
                            Text("AUTO PASS")
                                .font(.largeTitle.bold())
                        } else {
                            Text("\(result.total)")
                                .font(.system(size: 64, weight: .bold, design: .rounded))
                        }
                        OutcomeBadge(outcome: result.outcome)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)

                    RollSummaryView(result: result)
                }

                if result.isHeal {
                    Section("Heal") {
                        Picker("Target", selection: $healTarget) {
                            ForEach(store.characters) { character in
                                Text(character.name.isEmpty ? "Unnamed" : character.name)
                                    .tag(Optional(character.id))
                            }
                        }
                        Stepper("Amount: \(healAmount) HP", value: $healAmount,
                                in: 1...PlayerCharacter.maxHP)
                        Button {
                            applyHeal()
                        } label: {
                            Label("Apply Heal", systemImage: "cross.fill")
                        }
                        .disabled(healMessage != nil)
                        if let healMessage {
                            Text(healMessage).foregroundStyle(.green)
                        }
                    }
                }
            }
            .navigationTitle("Roll")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                healTarget = ownerID
                healAmount = max(1, min(PlayerCharacter.maxHP, result.extraTotal ?? 1))
            }
        }
    }

    private func applyHeal() {
        guard let id = healTarget,
              let index = store.characters.firstIndex(where: { $0.id == id }) else { return }
        let before = store.characters[index].hp
        store.characters[index].heal(healAmount)
        let target = store.characters[index]
        healMessage = "\(target.name) healed \(target.hp - before) HP (now \(target.hp)/\(PlayerCharacter.maxHP))"
    }
}

/// Text breakdown of a roll: chain, modifier, DC, outcome, effect dice, note.
struct RollSummaryView: View {
    let result: RollResult
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(result.label)
                    .font(compact ? .subheadline.weight(.semibold) : .headline)
                Spacer()
                OutcomeBadge(outcome: result.outcome)
            }
            Text(breakdown)
                .font(compact ? .caption : .callout)
                .foregroundStyle(.secondary)
            if let extra = extraLine {
                Text(extra).font(compact ? .caption : .callout)
            }
            if let note = result.note {
                Text(note).font(.caption.weight(.medium))
            }
        }
    }

    private var breakdown: String {
        let base = "\(result.attribute.shortName) \(result.die.label)"
        let mod = result.modifier.signedString
        if result.outcome == .autoPass, let dc = result.dc {
            let avg = String(format: "%g", result.die.average)
            return "\(base): avg \(avg) \(mod) meets DC \(dc) - automatic pass"
        }
        let chainText = result.chain.map(String.init).joined(separator: " + ")
        var text = result.exploded
            ? "\(base): (\(chainText)) exploded! \(mod) = \(result.total)"
            : "\(base): \(chainText) \(mod) = \(result.total)"
        if let dc = result.dc { text += " vs DC \(dc)" }
        return text
    }

    private var extraLine: String? {
        guard let dice = result.extraDice, let total = result.extraTotal else { return nil }
        let rolls = result.extraRolls.map(String.init).joined(separator: ", ")
        let kind = result.isHeal ? "Heal" : "Effect"
        return "\(kind) \(dice): [\(rolls)] = \(total)"
    }
}

struct OutcomeBadge: View {
    let outcome: RollOutcome

    var body: some View {
        switch outcome {
        case .pass: badge("PASS", .green)
        case .fail: badge("FAIL", .red)
        case .autoPass: badge("AUTO", .blue)
        case .noDC: EmptyView()
        }
    }

    private func badge(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.2), in: Capsule())
            .foregroundStyle(color)
    }
}
