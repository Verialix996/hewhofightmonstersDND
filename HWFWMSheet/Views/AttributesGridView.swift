import SwiftUI

struct AttributesGridView: View {
    @Binding var character: PlayerCharacter
    let onRoll: (Attribute) -> Void

    var body: some View {
        ForEach(Attribute.allCases) { attribute in
            let stat = $character.stat(attribute)
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(attribute.shortName).font(.headline)
                    Text(attribute.fullName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(width: 64, alignment: .leading)

                Picker("Die", selection: stat.die) {
                    ForEach(Die.allCases) { die in
                        Text(die.label).tag(die)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()

                Spacer(minLength: 0)

                Stepper(value: stat.score, in: 1...30) {
                    Text("\(stat.wrappedValue.score)").monospacedDigit()
                        + Text(" \(stat.wrappedValue.modifier.signedString)")
                        .foregroundColor(.secondary)
                }
                .fixedSize()

                Button {
                    onRoll(attribute)
                } label: {
                    Image(systemName: "dice").font(.title3)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Roll \(attribute.fullName)")
            }
        }
    }
}

extension Binding where Value == PlayerCharacter {
    /// A binding to one attribute's stat, creating a default if missing.
    func stat(_ attribute: Attribute) -> Binding<Stat> {
        Binding<Stat>(
            get: { wrappedValue.stat(attribute) },
            set: { wrappedValue.stats[attribute] = $0 }
        )
    }
}
