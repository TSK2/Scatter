import Foundation
import Testing
@testable import ScatterCore

@Suite("배경·글꼴·글자 색")
struct CustomizeTests {
    @Test func 글자_색_덩어리로_나누기() {
        let runs = InlineColor.runs("앞 {#c62828}빨강{/} 뒤")
        #expect(runs == [.init(text: "앞 ", color: nil), .init(text: "빨강", color: "#C62828"), .init(text: " 뒤", color: nil)])
        #expect(InlineColor.strip("{#1565C0}파랑{/}과 **굵게**") == "파랑과 **굵게**")
        #expect(Board.plainText("{#1565C0}파랑{/}과 **굵게**") == "파랑과 굵게")
        // 닫히지 않은 표시는 그대로
        #expect(InlineColor.strip("{#1565C0}미완") == "{#1565C0}미완")
    }

    @Test func 글꼴_저장과_예전_파일() throws {
        var b = Board(notes: [Note(id: "A", x: 0, y: 0, text: "a", overrides: NoteStyleOverride(font: NoteFont.serif))])
        b.settings.background = "#FFF8E1"
        b.settings.pattern = .dots
        let data = try BoardCodec.encode(b)
        let back = try BoardCodec.decode(data).board
        #expect(back.resolvedStyle(for: back.notes[0]).font == NoteFont.serif)
        #expect(back.settings.background == "#FFF8E1")
        #expect(back.settings.pattern == .dots)
        // 기본 글꼴 스타일은 font 키를 쓰지 않는다
        let plain = try JSONEncoder().encode(NoteStyle())
        #expect(!String(decoding: plain, as: UTF8.self).contains("\"font\""))
    }

    @Test func SVG_글꼴_배경_글자색() throws {
        var b = Board(notes: [Note(id: "A", x: 0, y: 0, text: "{#C62828}빨강{/}", overrides: NoteStyleOverride(font: NoteFont.mono))])
        b.settings.background = "#FFF8E1"
        let svg = try #require(SVGExport.render(b, height: { _ in 30 }))
        #expect(svg.contains("fill=\"#FFF8E1\""))
        #expect(svg.contains("<span style=\"color:#C62828\">빨강</span>"))
        #expect(svg.contains("monospace"))
        #expect(OutlineExport.markdown(b).contains("- 빨강"))
    }
}
