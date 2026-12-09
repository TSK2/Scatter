import Foundation
import Testing
@testable import ScatterCore

@Suite("이미지·모양·선 스타일")
struct ShapesImagesLinksTests {
    private let h: (String) -> Double = { _ in 30 }
    private let pixel = ImageAsset(type: "png", width: 400, height: 200, data: Data([0x89, 0x50, 0x4E, 0x47]))

    // MARK: - 하위 호환

    @Test func 예전_파일은_새_항목_없이도_열린다() throws {
        // 새 항목(align, borderWidth, color, width, curved, image, assets)이 하나도 없는 파일
        let json = """
        {"format":"scatter","version":1,"meta":{"title":"옛 파일","createdAt":"2026-12-08T13:00:00Z","updatedAt":"2026-12-08T13:00:00Z"},
         "styles":{"t":{"fill":"#FFFFFF","stroke":"#000000","textColor":"","border":"rounded","fontSize":18}},
         "notes":[{"id":"A","x":0,"y":0,"w":100,"text":"a","style":"t"},{"id":"B","x":200,"y":0,"w":100,"text":"b"}],
         "links":[{"id":"L","from":"A","to":"B","kind":"dotted","arrow":"none"}]}
        """
        let loaded = try BoardCodec.decode(Data(json.utf8))
        let style = try #require(loaded.board.styles["t"])
        #expect(style.align == .leading)
        #expect(style.borderWidth == 1)
        #expect(loaded.board.links[0].lineWidth == Link.defaultWidth)
        #expect(loaded.board.links[0].isCurved == false)
        #expect(loaded.board.assets.isEmpty)
        #expect(loaded.report.isClean)
    }

    @Test func 이미지가_없으면_assets_키를_쓰지_않는다() throws {
        let data = try BoardCodec.encode(Board(notes: [Note(id: "A", x: 0, y: 0)]))
        #expect(!String(decoding: data, as: UTF8.self).contains("\"assets\""))
    }

    @Test func 새_항목_저장_후_다시_열기() throws {
        var board = Board(title: "새 항목", now: Date(timeIntervalSince1970: 1_765_000_000), notes: [
            Note(id: "A", x: 0, y: 0, text: "a", overrides: NoteStyleOverride(border: .cloud, align: .center, borderWidth: 2)),
            Note(id: "B", x: 300, y: 0, text: "b"),
        ])
        board.toggleLink(between: "A", and: "B", kind: .dashed)
        board.setLinkStyle(among: ["A", "B"], color: .some("#C62828"), width: 3, curved: true)
        board.addImageNote(at: Point(0, 200), asset: pixel, id: "I")

        let loaded = try BoardCodec.decode(BoardCodec.encode(board))
        #expect(loaded.board == board)
        #expect(loaded.board.links[0].kind == .dashed)
        #expect(loaded.board.links[0].color == "#C62828")
        #expect(loaded.board.note(id: "I")?.image != nil)
    }

    // MARK: - 이미지

    @Test func 이미지_노트는_원본보다_넓어지지_않는다() {
        var board = Board()
        let small = ImageAsset(type: "jpeg", width: 120, height: 60, data: Data([1]))
        let id = board.addImageNote(at: Point(10.4, 20.6), asset: small)
        let note = board.note(id: id)
        #expect(note?.w == 120)
        #expect(note?.x == 10)
        #expect(board.assets.count == 1)
    }

    @Test func 노트를_지우면_안_쓰는_이미지도_정리() {
        var board = Board()
        let id = board.addImageNote(at: Point(0, 0), asset: pixel)
        board.deleteNotes([id])
        #expect(board.pruneAssets() == 1)
        #expect(board.assets.isEmpty)
    }

    @Test func 없는_이미지를_가리키면_이미지만_지운다() throws {
        var board = Board(notes: [Note(id: "A", x: 0, y: 0, text: "설명", image: "없음")])
        board.assets["안씀"] = pixel
        let report = board.repair()
        #expect(report.removedMissingImages == 1)
        #expect(report.removedUnusedAssets == 1)
        #expect(board.note(id: "A")?.text == "설명")
        #expect(board.note(id: "A")?.image == nil)
    }

    @Test func 이미지_노트를_다른_보드에_붙여넣기() throws {
        var a = Board()
        let id = a.addImageNote(at: Point(0, 0), asset: pixel)
        let clip = try #require(a.clip(of: [id]))
        #expect(clip.assets.count == 1)

        var b = Board()
        let pasted = b.paste(clip, offset: Point(10, 10))
        let note = try #require(b.note(id: pasted[0]))
        #expect(b.assets[note.image ?? ""] == pixel)

        // 같은 보드에 다시 붙여도 이미지는 하나만 (같은 키·같은 내용)
        a.paste(clip, offset: Point(20, 20))
        #expect(a.assets.count == 1)
    }

    @Test func SVG에_이미지와_선_스타일() throws {
        var board = Board(notes: [Note(id: "A", x: 0, y: 0, w: 100), Note(id: "B", x: 300, y: 0, w: 100)])
        board.toggleLink(between: "A", and: "B", kind: .dashed)
        board.setLinkStyle(among: ["A", "B"], color: .some("#1565C0"), width: 3, curved: true)
        board.addImageNote(at: Point(0, 200), asset: pixel)

        let svg = try #require(SVGExport.render(board, height: h))
        #expect(svg.contains("<image "))
        #expect(svg.contains("data:image/png;base64,"))
        #expect(svg.contains("<path d=\"M"))
        #expect(svg.contains("stroke=\"#1565C0\" stroke-width=\"3\""))
        #expect(svg.contains("stroke-dasharray=\"12 9\""))
    }

    @Test func 개요에서_글자_없는_이미지는_이미지로_표시() {
        var board = Board(title: "t")
        board.addImageNote(at: Point(0, 0), asset: pixel)
        #expect(OutlineExport.markdown(board).contains("- [이미지]"))
    }

    // MARK: - 모양·빠른 스타일

    @Test func 빠른_스타일은_모든_항목을_지정() {
        var board = Board(notes: [Note(id: "A", x: 0, y: 0)])
        board.applyOverride(QuickStyle.memo.override, to: ["A"])
        let style = board.resolvedStyle(for: board.notes[0])
        #expect(style == QuickStyle.memo.style)
        #expect(style.border == .sticky)

        // 다른 빠른 스타일로 바꾸면 앞의 설정이 남지 않는다
        board.applyOverride(QuickStyle.plain.override, to: ["A"])
        #expect(board.resolvedStyle(for: board.notes[0]) == NoteStyle.plain)
    }

    @Test func 정렬과_테두리_굵기만_바꾸기() {
        var board = Board(notes: [Note(id: "A", x: 0, y: 0)])
        board.applyOverride(NoteStyleOverride(border: .ellipse), to: ["A"])
        board.applyOverride(NoteStyleOverride(align: .trailing, borderWidth: 3), to: ["A"])
        let style = board.resolvedStyle(for: board.notes[0])
        #expect(style.border == .ellipse)
        #expect(style.align == .trailing)
        #expect(style.borderWidth == 3)
    }

    @Test func 곡선_조절점은_선의_한쪽으로() {
        let c = LinkGeometry.curveControl(start: Point(0, 0), end: Point(100, 0))
        #expect(c == Point(50, 20))
    }
}
