import Foundation
import Testing
@testable import ScatterCore

@Suite("복사·붙여넣기·연결 모양")
struct ClipboardTests {
    private func makeBoard() -> Board {
        var board = Board(
            styles: ["title": NoteStyle(border: .rounded, fontSize: 18)],
            notes: [
                Note(id: "A", x: 0, y: 0, text: "가", style: "title"),
                Note(id: "B", x: 200, y: 0, text: "나"),
                Note(id: "C", x: 0, y: 200, text: "다"),
            ]
        )
        board.toggleLink(between: "A", and: "B")
        board.toggleLink(between: "B", and: "C")
        return board
    }

    @Test func 클립은_선택한_노트와_그_사이_연결만() throws {
        let clip = try #require(makeBoard().clip(of: ["A", "B"]))
        #expect(clip.notes.map(\.id) == ["A", "B"])
        #expect(clip.links.count == 1)
        #expect(clip.styles.keys.sorted() == ["title"])
        #expect(clip.plainText == "가\n\n나")
    }

    @Test func 빈_선택은_클립_없음() {
        #expect(makeBoard().clip(of: []) == nil)
    }

    @Test func 붙여넣기는_새_ID와_오프셋() throws {
        var board = makeBoard()
        let clip = try #require(board.clip(of: ["A", "B"]))
        let newIDs = board.paste(clip, offset: Point(20, 20))

        #expect(newIDs.count == 2)
        #expect(Set(newIDs).isDisjoint(with: ["A", "B", "C"]))
        #expect(board.notes.count == 5)
        #expect(board.links.count == 3)
        let first = try #require(board.note(id: newIDs[0]))
        #expect(first.x == 20 && first.y == 20 && first.text == "가")
        // 새 연결은 새 노트끼리 이어져야 함
        #expect(board.link(between: newIDs[0], and: newIDs[1]) != nil)
        #expect(board.repair().isClean)
    }

    @Test func 다른_보드에_붙여넣으면_스타일도_따라감() throws {
        let clip = try #require(makeBoard().clip(of: ["A"]))
        var other = Board()
        let ids = other.paste(clip, offset: Point(0, 0))
        let note = try #require(other.note(id: ids[0]))
        #expect(other.resolvedStyle(for: note).fontSize == 18)
    }

    @Test func 클립_JSON_왕복() throws {
        let clip = try #require(makeBoard().clip(of: ["A", "B", "C"]))
        #expect(try BoardClip(jsonData: clip.jsonData()) == clip)
    }

    @Test func 외부_텍스트_붙여넣기() {
        var board = Board()
        #expect(board.pasteText("   ", at: Point(0, 0)) == nil)
        let id = board.pasteText("  회의 메모\n두 번째 줄 ", at: Point(5, 5))
        #expect(board.note(id: id ?? "")?.text == "회의 메모\n두 번째 줄")
    }

    @Test func 선택한_노트끼리의_연결_모양_변경() {
        var board = makeBoard()
        #expect(board.linkCount(among: ["A", "B"]) == 1)
        #expect(board.setLinkStyle(among: ["A", "B"], kind: .solid, arrow: .forward) == 1)
        #expect(board.link(between: "A", and: "B")?.arrow == .forward)
        // 선택 밖 연결(B-C)은 그대로
        #expect(board.link(between: "B", and: "C")?.kind == .dotted)
        // 이미 같은 모양이면 바뀐 수 0
        #expect(board.setLinkStyle(among: ["A", "B"], kind: .solid) == 0)
    }
}
