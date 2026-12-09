import Foundation
import Testing
@testable import ScatterCore

@Suite("개요: 배경 영역 = 장, 이미지 빼기")
struct OutlineSectionsTests {
    /// 1장 영역(위) 안에 A─B, 2장 영역(아래) 안에 C, 영역 밖에 D
    private func book() -> Board {
        var b = Board(title: "책", notes: [
            Note(id: "A", x: 20, y: 20, text: "도입"),
            Note(id: "B", x: 20, y: 80, text: "배경"),
            Note(id: "C", x: 20, y: 320, text: "본론"),
            Note(id: "D", x: 600, y: 20, text: "메모"),
        ])
        b.regions = [
            Region(id: "R2", x: 0, y: 300, w: 400, h: 200, title: nil),
            Region(id: "R1", x: 0, y: 0, w: 400, h: 200, title: "1장 시작"),
        ]
        b.toggleLink(between: "A", and: "B")
        return b
    }

    @Test func 영역마다_장으로_나뉜다() {
        let parts = OutlineExport.sections(book())
        #expect(parts.map(\.title) == ["1장 시작", "영역 2", nil])
        #expect(parts[0].nodes == [OutlineNode(text: "도입", children: [OutlineNode(text: "배경")])])
        #expect(parts[1].nodes.map(\.text) == ["본론"])
        #expect(parts[2].nodes.map(\.text) == ["메모"])
    }

    @Test func Markdown_장_머리글() {
        let md = OutlineExport.markdown(book(), options: .init(title: "내 책"))
        #expect(md.hasPrefix("# 내 책\n"))
        #expect(md.contains("## 1장 시작\n\n- 도입\n  - 배경\n"))
        #expect(md.contains("## 영역 2\n\n- 본론\n"))
        #expect(md.contains("## 기타\n\n- 메모\n"))
    }

    @Test func 장_나누기를_끄면_예전과_같다() {
        let md = OutlineExport.markdown(book(), options: .init(regionsAsSections: false))
        #expect(!md.contains("##"))
        #expect(md.contains("- 도입\n  - 배경\n"))
    }

    @Test func OPML_장은_한_단계_위_항목() {
        let xml = OutlineExport.opml(book())
        #expect(xml.contains("<outline text=\"1장 시작\">"))
        #expect(xml.contains("<outline text=\"기타\">"))
    }

    @Test func 이미지_노트를_빼면_아래_항목이_올라온다() {
        var b = Board(notes: [
            Note(id: "P", x: 0, y: 0, text: "", image: "img"),
            Note(id: "Q", x: 0, y: 100, text: "사진 설명"),
        ])
        b.assets["img"] = ImageAsset(type: "png", width: 10, height: 10, data: Data([1]))
        b.toggleLink(between: "P", and: "Q")
        #expect(OutlineExport.tree(b).map(\.text) == ["[이미지]"], "기본은 넣음")
        let parts = OutlineExport.sections(b, options: .init(includeImages: false))
        #expect(parts[0].nodes.map(\.text) == ["사진 설명"])
    }
}
