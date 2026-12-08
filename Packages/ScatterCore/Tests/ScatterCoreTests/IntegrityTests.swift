import Testing
@testable import ScatterCore

@Suite("무결성 검사")
struct IntegrityTests {
    private func makeBoard() -> Board {
        Board(notes: [
            Note(id: "A", x: 0, y: 0),
            Note(id: "B", x: 200, y: 0),
            Note(id: "C", x: 400, y: 0),
        ])
    }

    @Test func 정상_보드는_그대로() {
        var board = makeBoard()
        board.links = [Link(from: "A", to: "B")]
        let report = board.repair()
        #expect(report.isClean)
        #expect(board.links.count == 1)
    }

    @Test func 없는_노트를_가리키는_링크_제거() {
        var board = makeBoard()
        board.links = [Link(from: "A", to: "Z"), Link(from: "A", to: "B")]
        let report = board.repair()
        #expect(report.removedDanglingLinks == 1)
        #expect(board.links.map(\.to) == ["B"])
    }

    @Test func 자기_자신_링크_제거() {
        var board = makeBoard()
        board.links = [Link(from: "A", to: "A")]
        #expect(board.repair().removedSelfLinks == 1)
        #expect(board.links.isEmpty)
    }

    @Test func 중복_링크는_방향_상관없이_하나만() {
        var board = makeBoard()
        board.links = [
            Link(id: "1", from: "A", to: "B"),
            Link(id: "2", from: "B", to: "A"),
            Link(id: "3", from: "A", to: "B"),
        ]
        #expect(board.repair().removedDuplicateLinks == 2)
        #expect(board.links.map(\.id) == ["1"])
    }

    @Test func 중복_노트는_첫_번째만() {
        var board = makeBoard()
        board.notes.append(Note(id: "A", x: 999, y: 999))
        #expect(board.repair().removedDuplicateNotes == 1)
        #expect(board.note(id: "A")?.x == 0)
    }

    @Test func 너무_좁은_노트_너비_보정() {
        var board = makeBoard()
        board.notes[0].w = 1
        #expect(board.repair().clampedNoteWidths == 1)
        #expect(board.notes[0].w == Note.minWidth)
    }
}
