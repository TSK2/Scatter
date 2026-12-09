import Testing
@testable import ScatterCore

@Suite("개요 내보내기 (Markdown·OPML)")
struct OutlineExportTests {
    /// 제목(T) ─ 가(A, 위) ─ 다(C)
    ///        └ 나(B, 아래)
    /// 따로(L, 연결 없음)
    private func makeBoard() -> Board {
        var b = Board(
            title: "기획",
            styles: ["title": NoteStyle(fontSize: 18)],
            notes: [
                Note(id: "A", x: 200, y: 0, text: "가"),
                Note(id: "T", x: 0, y: 50, text: "**제목**", style: "title"),
                Note(id: "B", x: 200, y: 100, text: "나\n두 줄"),
                Note(id: "C", x: 400, y: 0, text: "다 & <특수>"),
                Note(id: "L", x: 0, y: 300, text: "따로"),
            ]
        )
        b.toggleLink(between: "T", and: "A")
        b.toggleLink(between: "B", and: "T") // 방향 상관없음
        b.toggleLink(between: "A", and: "C")
        return b
    }

    @Test func 트리_구조() {
        let tree = OutlineExport.tree(makeBoard())
        #expect(tree.map(\.text) == ["**제목**", "따로"]) // 프리셋 노트가 뿌리
        #expect(tree[0].children.map(\.text) == ["가", "나\n두 줄"])
        #expect(tree[0].children[0].children.map(\.text) == ["다 & <특수>"])
    }

    @Test func 마크다운() {
        let md = OutlineExport.markdown(makeBoard())
        #expect(md == """
        # 기획

        - **제목**
          - 가
            - 다 & <특수>
          - 나 두 줄
        - 따로

        """)
    }

    @Test func OPML() {
        let opml = OutlineExport.opml(makeBoard())
        #expect(opml.contains("<title>기획</title>"))
        #expect(opml.contains("<outline text=\"제목\">")) // 서식 기호 제거
        #expect(opml.contains("<outline text=\"다 &amp; &lt;특수&gt;\"/>"))
        #expect(opml.contains("<outline text=\"따로\"/>"))
        #expect(opml.hasSuffix("</body>\n</opml>\n"))
    }

    @Test func 순환_연결도_끝난다() {
        var b = Board(notes: [Note(id: "A", x: 0, y: 0, text: "A"), Note(id: "B", x: 0, y: 10, text: "B"),
                              Note(id: "C", x: 0, y: 20, text: "C")])
        b.toggleLink(between: "A", and: "B")
        b.toggleLink(between: "B", and: "C")
        b.toggleLink(between: "C", and: "A")
        let tree = OutlineExport.tree(b)
        #expect(tree.count == 1)
        #expect(tree[0].children.map(\.text) == ["B", "C"])
    }
}
