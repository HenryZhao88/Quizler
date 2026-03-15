import Testing
@testable import Quizler

struct BulkImportParserTests {

    @Test func parsesBasicLine() {
        let results = BulkImportParser.parse("Mitochondria | Powerhouse of the cell")
        #expect(results.count == 1)
        guard case .success(let card) = results[0] else {
            Issue.record("Expected success"); return
        }
        #expect(card.front == "Mitochondria")
        #expect(card.back == "Powerhouse of the cell")
    }

    @Test func trimsWhitespace() {
        let results = BulkImportParser.parse("  Front  |  Back  ")
        guard case .success(let card) = results[0] else {
            Issue.record("Expected success"); return
        }
        #expect(card.front == "Front")
        #expect(card.back == "Back")
    }

    @Test func ignoresBlankLines() {
        let input = "A | 1\n\n\nB | 2\n"
        let results = BulkImportParser.parse(input)
        #expect(results.count == 2)
    }

    @Test func marksLineWithoutPipeAsFailure() {
        let results = BulkImportParser.parse("no pipe here")
        guard case .failure(let line) = results[0] else {
            Issue.record("Expected failure"); return
        }
        #expect(line == "no pipe here")
    }

    @Test func handlesMultipleLinesWithMixed() {
        let input = """
        Good | Card
        bad line
        Also Good | Also a card
        """
        let results = BulkImportParser.parse(input)
        #expect(results.count == 3)
        guard case .success = results[0] else { Issue.record("Line 1 should succeed"); return }
        guard case .failure = results[1] else { Issue.record("Line 2 should fail"); return }
        guard case .success = results[2] else { Issue.record("Line 3 should succeed"); return }
    }

    @Test func validCardsFiltersFailures() {
        let input = "Good | Card\nbad line\nAlso | Good"
        let valid = BulkImportParser.validCards(from: input)
        #expect(valid.count == 2)
    }

    @Test func emptyFrontOrBackIsFailure() {
        let results1 = BulkImportParser.parse("| Back")
        let results2 = BulkImportParser.parse("Front |")
        guard case .failure = results1[0] else { Issue.record("Empty front should fail"); return }
        guard case .failure = results2[0] else { Issue.record("Empty back should fail"); return }
    }

    @Test func pipeOnlyDelimiterNoSpaceRequired() {
        // Pipe without surrounding spaces should still work
        let results = BulkImportParser.parse("Front|Back")
        guard case .success(let card) = results[0] else {
            Issue.record("Expected success"); return
        }
        #expect(card.front == "Front")
        #expect(card.back == "Back")
    }
}
