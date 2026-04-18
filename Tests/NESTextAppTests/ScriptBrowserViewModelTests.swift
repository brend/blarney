import XCTest
import NESTextCore
@testable import NESTextApp

@MainActor
final class ScriptBrowserViewModelTests: XCTestCase {
    func testSearchFiltersByKeyAndEditedText() {
        let vm = ScriptBrowserViewModel()
        let script = makeScript()

        vm.searchText = "sword"
        let byText = vm.entries(in: script, issues: [])
        XCTAssertEqual(byText.map(\.key), ["ITEM_002"])

        vm.searchText = "npc_001"
        let byKey = vm.entries(in: script, issues: [])
        XCTAssertEqual(byKey.map(\.key), ["NPC_001"])
    }

    func testIssueFilteringRespectsSeverity() {
        let vm = ScriptBrowserViewModel()
        let script = makeScript()
        let issues = [
            ValidationIssue(entryID: script.allEntries[0].id, message: "Overflow", severity: .error),
            ValidationIssue(entryID: script.allEntries[1].id, message: "Style", severity: .warning)
        ]

        vm.showEntriesWithIssuesOnly = true
        vm.issueFilter = .errors
        XCTAssertEqual(vm.entries(in: script, issues: issues).map(\.key), ["NPC_001"])

        vm.issueFilter = .warnings
        XCTAssertEqual(vm.entries(in: script, issues: issues).map(\.key), ["ITEM_002"])
    }

    func testBrowserStateRoundTrip() {
        let vm = ScriptBrowserViewModel()
        vm.selectedGroupID = "dialogue"
        vm.selectedEntryID = UUID(uuidString: "33333333-3333-3333-3333-333333333333")
        vm.searchText = "pause"
        vm.showEntriesWithIssuesOnly = true
        vm.issueFilter = .warnings

        let state = vm.makeState()

        let restored = ScriptBrowserViewModel()
        restored.restore(from: state)

        XCTAssertEqual(restored.selectedGroupID, "dialogue")
        XCTAssertEqual(restored.selectedEntryID?.uuidString, "33333333-3333-3333-3333-333333333333")
        XCTAssertEqual(restored.searchText, "pause")
        XCTAssertTrue(restored.showEntriesWithIssuesOnly)
        XCTAssertEqual(restored.issueFilter, .warnings)
    }

    private func makeScript() -> ExtractedScript {
        let entries = [
            ScriptEntry(
                id: UUID(uuidString: "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")!,
                key: "NPC_001",
                sourceBank: nil,
                sourceOffset: 0x1000,
                sourceLength: 8,
                originalBytes: [],
                originalTokens: [.glyph("HELLO")],
                editedTokens: [.glyph("HELLO")],
                notes: nil,
                tableID: "main",
                regionID: "region",
                extractionPlanID: "plan",
                terminationMode: .terminated(byte: 0xFF)
            ),
            ScriptEntry(
                id: UUID(uuidString: "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb")!,
                key: "ITEM_002",
                sourceBank: nil,
                sourceOffset: 0x1010,
                sourceLength: 8,
                originalBytes: [],
                originalTokens: [.glyph("POTION")],
                editedTokens: [.glyph("SWORD")],
                notes: nil,
                tableID: "main",
                regionID: "region",
                extractionPlanID: "plan",
                terminationMode: .terminated(byte: 0xFF)
            )
        ]

        return ExtractedScript(groups: [ScriptGroup(id: "dialogue", name: "Dialogue", entries: entries)])
    }
}
