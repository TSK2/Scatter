import Testing
@testable import ScatterCore

@Suite("정렬·분배·쌓기·격자")
struct LayoutTests {
    // 높이: A=20, B=40, C=30
    private let h: (String) -> Double = { ["A": 20, "B": 40, "C": 30][$0] ?? 30 }

    private func makeBoard() -> Board {
        Board(notes: [
            Note(id: "A", x: 10, y: 0, w: 100),
            Note(id: "B", x: 50, y: 100, w: 60),
            Note(id: "C", x: 300, y: 40, w: 80),
        ])
    }

    @Test func 왼쪽_정렬() {
        var b = makeBoard()
        b.align(["A", "B", "C"], to: .left, height: h)
        #expect(b.notes.map(\.x) == [10, 10, 10])
    }

    @Test func 오른쪽_정렬은_너비를_고려() {
        var b = makeBoard()
        b.align(["A", "B", "C"], to: .right, height: h) // 가장 오른쪽 끝 380
        #expect(b.notes.map(\.x) == [280, 320, 300])
    }

    @Test func 아래_정렬은_높이를_고려() {
        var b = makeBoard()
        b.align(["A", "B"], to: .bottom, height: h) // B 아래 끝 140
        #expect(b.note(id: "A")?.y == 120)
        #expect(b.note(id: "B")?.y == 100)
        #expect(b.note(id: "C")?.y == 40) // 선택 밖
    }

    @Test func 가운데_정렬() {
        var b = makeBoard()
        b.align(["A", "C"], to: .centerX, height: h) // 10..380 → 중심 195
        #expect(b.note(id: "A")?.x == 145)
        #expect(b.note(id: "C")?.x == 155)
    }

    @Test func 하나만_선택하면_정렬_안_함() {
        var b = makeBoard()
        b.align(["A"], to: .right, height: h)
        #expect(b.notes == makeBoard().notes)
    }

    @Test func 가로_균등_분배() {
        var b = Board(notes: [
            Note(id: "A", x: 0, y: 0, w: 100),
            Note(id: "B", x: 120, y: 0, w: 100),
            Note(id: "C", x: 400, y: 0, w: 100),
        ])
        b.distribute(["A", "B", "C"], along: .horizontal, height: h)
        // 전체 0..500, 노트 합 300 → 간격 100
        #expect(b.notes.map(\.x) == [0, 200, 400])
    }

    @Test func 세로_균등_분배() {
        var b = Board(notes: [
            Note(id: "A", x: 0, y: 0),   // h 20
            Note(id: "B", x: 0, y: 30),  // h 40
            Note(id: "C", x: 0, y: 170), // h 30 → 끝 200
        ])
        b.distribute(["A", "B", "C"], along: .vertical, height: h)
        // 전체 0..200, 높이 합 90 → 간격 55
        #expect(b.notes.map(\.y) == [0, 75, 170])
    }

    @Test func 쌓기는_맨_위_노트_아래로() {
        var b = makeBoard()
        b.stack(["A", "B", "C"], spacing: 6, height: h)
        // 순서: A(y0) → C(y40) → B(y100)
        #expect(pos(b, "A") == [10, 0])
        #expect(pos(b, "C") == [10, 26])
        #expect(pos(b, "B") == [10, 62])
    }

    @Test func 격자_맞춤() {
        #expect(Board.snap(14) == 10)
        #expect(Board.snap(15) == 20)
        #expect(Board.snap(-6) == -10)
        var b = Board(notes: [Note(id: "A", x: 13, y: 27)])
        b.snapToGrid(["A"])
        #expect(pos(b, "A") == [10, 30])
    }
}

/// 노트 위치 [x, y] (없으면 빈 배열)
func pos(_ board: Board, _ id: String) -> [Double] {
    board.note(id: id).map { [$0.x, $0.y] } ?? []
}
