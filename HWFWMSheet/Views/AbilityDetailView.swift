import SwiftUI

/// Read-only explanation of one ability: type, description, rules and how it rolls.
struct AbilityDetailView: View {
    @Binding var ability: Ability
    let essence: Essence
    let essenceLabel: String
    let character: PlayerCharacter
    /// Called when the player taps Roll. The parent rolls after this sheet has closed.
    let onRoll: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showEdit = false

    private var parsed: ParsedDetails { ParsedDetails(ability.details) }
    private var stat: Stat { character.stat(essence.linkedAttribute) }
    private var effect: DiceExpression? { DiceExpression(ability.dice) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(ability.name.isEmpty ? "Unnamed ability" : ability.name)
                                .font(.title2.bold())
                            if ability.isHeal {
                                Image(systemName: "cross.fill").foregroundStyle(.green)
                            }
                        }
                        Text(essenceLabel)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let type = parsed.type {
                            Text(type)
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.accentColor.opacity(0.15), in: Capsule())
                                .foregroundStyle(.tint)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if !parsed.description.isEmpty {
                    Section("Description") {
                        Text(parsed.description)
                            .textSelection(.enabled)
                    }
                }

                if let rules = parsed.rules {
                    Section("Rules") {
                        Text(rules)
                            .textSelection(.enabled)
                    }
                }

                if parsed.description.isEmpty && parsed.rules == nil {
                    Section("Description") {
                        Text("No description yet. Tap Edit to add one.")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    LabeledContent("Check",
                                   value: "\(essence.linkedAttribute.fullName) \(stat.die.label) \(stat.modifier.signedString)")
                    LabeledContent("Effect dice", value: effect?.description ?? "None")
                    if ability.isHeal {
                        LabeledContent("Heals", value: "Yes")
                    }
                    Button {
                        dismiss()
                        onRoll()
                    } label: {
                        Label("Roll \(ability.name.isEmpty ? "ability" : ability.name)",
                              systemImage: "dice.fill")
                    }
                } header: {
                    Text("How it rolls")
                } footer: {
                    Text(rollExplanation)
                }
            }
            .navigationTitle("Ability")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Edit") { showEdit = true }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showEdit) {
                AbilityEditView(ability: $ability)
            }
        }
    }

    private var rollExplanation: String {
        var text = "Rolls the \(essence.linkedAttribute.shortName) die (\(stat.die.label)) and adds the "
            + "\(essence.linkedAttribute.shortName) modifier (\(stat.modifier.signedString)). "
            + "A max roll explodes: roll again and add."
        if let effect {
            text += " The effect dice (\(effect)) are rolled alongside and don't explode."
        }
        if ability.isHeal {
            text += " As a heal, the result can restore HP to any character, even in combat."
        }
        return text
    }
}

/// Splits ability text into an optional type tag, a description and optional rules.
/// Matches the example characters' format: "TYPE\n\nDescription\n\nProposed rules: ...".
/// Free-form text simply ends up as the description.
struct ParsedDetails: Equatable {
    var type: String?
    var description: String
    var rules: String?

    init(_ text: String) {
        var paragraphs = text
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if let first = paragraphs.first, paragraphs.count > 1, ParsedDetails.isTypeTag(first) {
            type = first
            paragraphs.removeFirst()
        }

        var rulesParts: [String] = []
        var descriptionParts: [String] = []
        for paragraph in paragraphs {
            if let range = paragraph.range(of: "rules:", options: [.caseInsensitive, .anchored])
                ?? paragraph.range(of: "proposed rules:", options: [.caseInsensitive, .anchored]) {
                rulesParts.append(paragraph[range.upperBound...].trimmingCharacters(in: .whitespaces))
            } else {
                descriptionParts.append(paragraph)
            }
        }
        description = descriptionParts.joined(separator: "\n\n")
        rules = rulesParts.isEmpty ? nil : rulesParts.joined(separator: "\n\n")
    }

    /// A short all-caps line such as "ACTIVE / CONJURATION".
    private static func isTypeTag(_ text: String) -> Bool {
        text.count <= 60
            && !text.contains("\n")
            && text.contains(where: \.isLetter)
            && text == text.uppercased()
    }
}
