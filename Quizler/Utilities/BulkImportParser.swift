import Foundation

struct ParsedCard {
    let front: String
    let back: String
}

enum ParseLineResult {
    case success(ParsedCard)
    case failure(String)
}

struct BulkImportParser {

    static func parse(_ text: String) -> [ParseLineResult] {
        text
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .map { parseLine($0) }
    }

    static func parseLine(_ line: String) -> ParseLineResult {
        guard let pipeIndex = line.firstIndex(of: "|") else {
            return .failure(line)
        }
        let front = String(line[line.startIndex..<pipeIndex])
            .trimmingCharacters(in: .whitespaces)
        let afterPipe = line.index(after: pipeIndex)
        let back = String(line[afterPipe...])
            .trimmingCharacters(in: .whitespaces)
        guard !front.isEmpty, !back.isEmpty else {
            return .failure(line)
        }
        return .success(ParsedCard(front: front, back: back))
    }

    static func validCards(from text: String) -> [ParsedCard] {
        parse(text).compactMap {
            if case .success(let card) = $0 { return card }
            return nil
        }
    }
}
