import Testing
@testable import ScatterCore

@Suite("모델")
struct ModelTests {
    @Test func ID는_10자_영숫자() {
        let id = ScatterID.make()
        #expect(id.count == ScatterID.length)
        #expect(id.allSatisfy { $0.isLetter || $0.isNumber })
    }

    @Test func ID는_겹치지_않는다() {
        let ids = (0..<10_000).map { _ in ScatterID.make() }
        #expect(Set(ids).count == ids.count)
    }

    @Test func 노트_너비는_최소값_이상() {
        let note = Note(x: 0, y: 0, w: 5)
        #expect(note.w == Note.minWidth)
    }

    @Test func 링크_끝점키는_방향과_무관() {
        let a = Link(from: "A", to: "B")
        let b = Link(from: "B", to: "A")
        #expect(a.endpointKey == b.endpointKey)
    }

    @Test func 스타일_덮어쓰기() {
        let base = NoteStyle(fill: "#FFFFFF", fontSize: 14)
        let resolved = NoteStyleOverride(fontSize: 20).applied(to: base)
        #expect(resolved.fill == "#FFFFFF")
        #expect(resolved.fontSize == 20)
    }

    @Test func 프리셋이_없으면_기본_스타일() {
        let note = Note(x: 0, y: 0, style: "없는프리셋")
        let board = Board(notes: [note])
        #expect(board.resolvedStyle(for: note) == .plain)
    }
}
