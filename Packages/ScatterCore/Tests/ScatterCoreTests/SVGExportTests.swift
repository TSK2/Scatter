import Foundation
import Testing
@testable import ScatterCore

@Suite("SVG 내보내기")
struct SVGExportTests {
    private let h: (String) -> Double = { _ in 30 }

    private func occurrences(_ needle: String, in s: String) -> Int {
        s.components(separatedBy: needle).count - 1
    }

    @Test func 빈_보드는_nil() {
        #expect(SVGExport.render(Board(), height: h) == nil)
    }

    @Test func 예제_보드_구성요소() throws {
        var board = Board(title: "테스트", notes: [
            Note(id: "A", x: 0, y: 0, w: 100, text: "**굵게** 와 *기울임*"),
            Note(id: "B", x: 200, y: 0, w: 100, text: "B"),
            Note(id: "C", x: 0, y: 200, w: 100, text: "C"),
        ])
        board.toggleLink(between: "A", and: "B")
        board.toggleLink(between: "A", and: "C", kind: .solid, arrow: .forward)
        board.regions = [Region(x: -10, y: -10, w: 330, h: 60, title: "묶음")]

        let svg = try #require(SVGExport.render(board, height: h))
        #expect(svg.hasPrefix("<?xml"))
        #expect(svg.contains("<title>테스트</title>"))
        #expect(occurrences("<foreignObject", in: svg) == 3)
        #expect(occurrences("<line ", in: svg) == 2)
        #expect(occurrences("stroke-dasharray", in: svg) == 1)
        #expect(occurrences("marker-end=\"url(#arrow)\"", in: svg) == 1)
        #expect(svg.contains("<b>굵게</b> 와 <i>기울임</i>"))
        #expect(svg.contains(">묶음</text>"))
        // 크기 = 영역 포함 전체 + 여백 24×2
        #expect(svg.contains("width=\"378\""))
    }

    @Test func 특수문자는_이스케이프() throws {
        let board = Board(notes: [Note(id: "A", x: 0, y: 0, text: "<script> & \"따옴표\"")])
        let svg = try #require(SVGExport.render(board, height: h))
        #expect(svg.contains("&lt;script&gt; &amp; &quot;따옴표&quot;"))
        #expect(!svg.contains("<script>"))
    }

    @Test func 잘못된_색은_기본값으로() {
        #expect(SVGExport.color("red\" onload=\"x", fallback: "#000000") == "#000000")
        #expect(SVGExport.color("#AABBCC", fallback: "#000000") == "#AABBCC")
    }
}
