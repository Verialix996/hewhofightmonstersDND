import Foundation

/// The four character attributes. Each rolls a die the player picks (d8/d10/d12/d20).
enum Attribute: String, Codable, CaseIterable, Identifiable, CodingKeyRepresentable {
    case power, speed, spirit, recovery

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .power: return "PWR"
        case .speed: return "SPD"
        case .spirit: return "SPI"
        case .recovery: return "REC"
        }
    }

    var fullName: String { rawValue.capitalized }
}
