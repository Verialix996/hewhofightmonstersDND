import SwiftUI

/// The rows for one essence or the confluence. Placed inside a Form Section.
struct EssenceCardView: View {
    let placeholder: String
    @Binding var essence: Essence
    let character: PlayerCharacter
    var isEditing = true
    let onRollEssence: () -> Void
    let onRollAbility: (Ability) -> Void

    @State private var viewing: AbilityTarget?
    /// Ability to roll once the detail sheet has finished closing.
    @State private var pendingRoll: Ability?

    var body: some View {
        if isEditing {
            TextField("\(placeholder) name", text: $essence.name)
                .font(.headline)

            Picker("Linked stat", selection: $essence.linkedAttribute) {
                ForEach(Attribute.allCases) { attribute in
                    Text(character.statSummary(attribute)).tag(attribute)
                }
            }
        } else {
            Text(essence.name.isEmpty ? "\(placeholder) (no name)" : essence.name)
                .font(.headline)
                .foregroundStyle(essence.name.isEmpty ? .secondary : .primary)
            LabeledContent("Linked stat", value: character.statSummary(essence.linkedAttribute))
        }

        Button(action: onRollEssence) {
            Label("Roll check (\(character.statSummary(essence.linkedAttribute)))",
                  systemImage: "dice")
        }

        ForEach(Array(essence.abilities.enumerated()), id: \.element.id) { index, ability in
            HStack(alignment: .center) {
                Button {
                    viewing = AbilityTarget(id: index)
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
        .sheet(item: $viewing, onDismiss: {
            if let ability = pendingRoll {
                pendingRoll = nil
                onRollAbility(ability)
            }
        }) { target in
            let abilityBinding = $essence.abilities[target.id]
            AbilityDetailView(
                ability: abilityBinding,
                essence: essence,
                essenceLabel: essence.name.isEmpty ? placeholder : essence.name,
                character: character,
                onRoll: { pendingRoll = abilityBinding.wrappedValue }
            )
        }
    }
}

private struct AbilityTarget: Identifiable {
    let id: Int
}

private struct AbilityRowLabel: View {
    let ability: Ability
    let slot: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text(ability.name.isEmpty ? "Ability \(slot) - tap to view" : ability.name)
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
                    .lineLimit(3)
            }
            if !ability.dice.isEmpty {
                Text("Effect: \(ability.dice)")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.tint)
            }
        }
        .padding(.trailing, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .trailing) {
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}
