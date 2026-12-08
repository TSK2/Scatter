import Testing
@testable import ScatterCore

@Suite("편집 연산")
struct EditingTests {
    private let h: (String) -> Double = { _ in 30 }

    private func makeBoard() -> Board {
        Board(notes: [
            Note(id: "A", x: 0, y: 0, w: 100),
            Note(id: "B", x: 200, y: 0, w: 100),
            Note(id: "C", x: 0, y: 200, w: 100),
        ])
    }

    @Test func 노트_추가는_좌표를_반올림() {
        var board = Board()
        let id = board.addNote(at: Point(10.4, 20.6), text: "새 노트")
        let note = board.note(id: id)
        #expect(note?.x == 10)
        #expect(note?.y == 21)
        #expect(note?.text == "새 노트")
    }

    @Test func 선택한_노트만_이동() {
        var board = makeBoard()
        board.moveNotes(["A", "B"], by: Point(5, -5))
        #expect(board.note(id: "A")?.x == 5)
        #expect(board.note(id: "B")?.y == -5)
        #expect(board.note(id: "C")?.x == 0)
    }

    @Test func 노트_삭제는_붙은_연결도_삭제() {
        var board = makeBoard()
        board.toggleLink(between: "A", and: "B")
        board.toggleLink(between: "B", and: "C")
        board.toggleLink(between: "A", and: "C")
        board.deleteNotes(["B"])
        #expect(board.notes.map(\.id) == ["A", "C"])
        #expect(board.links.count == 1)
        #expect(board.link(between: "C", and: "A") != nil)
    }

    @Test func 연결_토글() {
        var board = makeBoard()
        guard case .added = board.toggleLink(between: "A", and: "B") else {
            Issue.record("연결이 추가되어야 함")
            return
        }
        // 반대 방향으로 다시 토글해도 같은 연결로 보고 끊는다
        #expect(board.toggleLink(between: "B", and: "A") == .removed)
        #expect(board.links.isEmpty)
    }

    @Test func 자기_자신이나_없는_노트는_연결_안_함() {
        var board = makeBoard()
        #expect(board.toggleLink(between: "A", and: "A") == .unchanged)
        #expect(board.toggleLink(between: "A", and: "Z") == .unchanged)
        #expect(board.links.isEmpty)
    }

    @Test func 화살표_연결() {
        var board = makeBoard()
        board.toggleLink(between: "A", and: "B", kind: .solid, arrow: .forward)
        #expect(board.links.first?.arrow == .forward)
        #expect(board.links.first?.kind == .solid)
    }

    @Test func 위치로_노트_찾기는_맨_위_노트() {
        var board = makeBoard()
        board.addNote(at: Point(50, 10), id: "D") // A 위에 겹쳐 나중에 추가
        #expect(board.noteID(at: Point(60, 15), height: h) == "D")
        #expect(board.noteID(at: Point(60, 15), excluding: ["D"], height: h) == "A")
        #expect(board.noteID(at: Point(150, 100), height: h) == nil)
    }

    @Test func 사각형_선택() {
        let board = makeBoard()
        let ids = board.noteIDs(intersecting: Rect(x: -10, y: -10, w: 320, h: 50), height: h)
        #expect(ids == ["A", "B"])
    }

    @Test func 전체_영역() {
        #expect(Board().contentBounds(height: h) == nil)
        #expect(makeBoard().contentBounds(height: h) == Rect(x: 0, y: 0, w: 300, h: 230))
    }

    @Test func 너비는_최소값_이상() {
        var board = makeBoard()
        board.setWidth(3, of: "A")
        #expect(board.note(id: "A")?.w == Note.minWidth)
    }
}
