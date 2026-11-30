import SwiftUI

struct AbilityEditView: View {
    @Binding var ability: Ability
    @Environment(\.dismiss) private var dismiss

    private var diceIsInvalid: Bool {
        !ability.dice.isEmpty && DiceExpression(ability.dice) == nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Ability") {
                    TextField("Name", text: $ability.name)
                    TextField("Description", text: $ability.details, axis: .vertical)
                        .lineLimit(3...10)
                }

                Section {
                    TextField("e.g. 2d6+1", text: $ability.dice)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.body.monospaced())
                    if diceIsInvalid {
                        Text("Not a valid dice expression")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("Effect dice (optional)")
                } footer: {
                    Text("Rolled alongside the stat check, e.g. damage or the amount healed.")
                }

                Section {
                    Toggle("Heals", isOn: $ability.isHeal)
                } footer: {
                    Text("Heal abilities are the only way to restore HP during combat.")
                }
            }
            .navigationTitle("Edit Ability")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
