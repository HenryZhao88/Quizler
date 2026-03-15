import Foundation

enum StudyMode: String, CaseIterable, Identifiable, Codable {
    case standard = "Standard"
    case longTermMemory = "Long-term Memory"

    var id: String { rawValue }
}
