import SwiftUI

/// The rows for one essence or the confluence. Placed inside a Form Section.
struct EssenceCardView: View {
    let placeholder: String
    @Binding var essence: Essence
    let character: PlayerCharacter
    let onRollEssence: () -> Void
    let onRollAbility: (Ability) -> Void

    @State private var editing: EditTarget?

    var body: some View {
        TextField("\(placeholder) name", text: $essence.name)
            .font(.headline)

        Picker("Linked stat", selection: $essence.linkedAttribute) {
            ForEach(Attribute.allCases) { attribute in
                Text(character.statSummary(attribute)).tag(attribute)
            }
        }

        Button(action: onRollEssence) {
            Label("Roll check (\(character.statSummary(essence.linkedAttribute)))",
                  systemImage: "dice")
        }

        ForEach(Array(essence.abilities.enumerated()), id: \.element.id) { index, ability in
            HStack(alignment: .center) {
                Button {
                    editing = EditTarget(id: index)
                } label: {
                    AbilityRowLabel(ability: ability, slot: index + 1)
                }
                .buttonStyle(.plain)

                Button {
                    onRollAbility(ability)
                } label: {
                    Image(systemName: "dice.fill").font(.title3)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Roll \(ability.name)")
            }
        }
        .sheet(item: $editing) { target in
            AbilityEditView(ability: $essence.abilities[target.id])
        }
    }
}

private struct EditTarget: Identifiable {
    let id: Int
}

private struct AbilityRowLabel: View {
    let ability: Ability
    let slot: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text(ability.name.isEmpty ? "Ability \(slot) - tap to edit" : ability.name)
                    .foregroundStyle(ability.name.isEmpty ? Color.secondary : Color.primary)
                if ability.isHeal {
                    Image(systemName: "cross.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }
            if !ability.details.isEmpty {
                Text(ability.details)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            if !ability.dice.isEmpty {
                Text("Effect: \(ability.dice)")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.tint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
