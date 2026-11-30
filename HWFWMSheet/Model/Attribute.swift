import Foundation

/// The six D&D attributes.
enum Attribute: String, Codable, CaseIterable, Identifiable, CodingKeyRepresentable {
    case str, dex, con, int, wis, cha

    var id: String { rawValue }

    var shortName: String { rawValue.uppercased() }

    var fullName: String {
        switch self {
        case .str: return "Strength"
        case .dex: return "Dexterity"
        case .con: return "Constitution"
        case .int: return "Intelligence"
        case .wis: return "Wisdom"
        case .cha: return "Charisma"
        }
    }
}
