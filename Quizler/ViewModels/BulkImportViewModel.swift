import Observation
import Foundation

@Observable
final class BulkImportViewModel {
    var inputText: String = ""

    var parseResults: [ParseLineResult] {
        guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        return BulkImportParser.parse(inputText)
    }

    var validCards: [ParsedCard] { parseResults.compactMap { if case .success(let c) = $0 { return c }; return nil } }
    var errorCount: Int { parseResults.filter { if case .failure = $0 { return true }; return false }.count }
    var hasValidCards: Bool { !validCards.isEmpty }
}
