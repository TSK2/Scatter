import Testing
@testable import ScatterCore

@Suite("배경 영역")
struct RegionTests {
    private let h: (String) -> Double = { _ in 30 }

    private func makeBoard() -> Board {
        Board(notes: [
            Note(id: "A", x: 0, y: 0, w: 100),
            Note(id: "B", x: 200, y: 50, w: 100),
            Note(id: "C", x: 1000, y: 1000, w: 100),
        ])
    }

    @Test func 선택한_노트를_감싸는_영역() throws {
        var b = makeBoard()
        let added = b.addRegion(around: ["A", "B"], title: "묶음", height: h)
        let id = try #require(added)
        let r = try #require(b.region(id: id))
        // 노트 범위 0..300 × 0..80, 여백 20, 제목 22
        #expect([r.x, r.y, r.w, r.h] == [-20, -42, 340, 142])
        #expect(r.title == "묶음")
        #expect(b.noteIDs(inRegion: id, height: h) == ["A", "B"])
    }

    @Test func 영역을_옮기면_안의_노트도_같이() throws {
        var b = makeBoard()
        let added = b.addRegion(around: ["A", "B"], height: h)
        let id = try #require(added)
        let inside = b.noteIDs(inRegion: id, height: h)
        b.moveRegion(id, by: Point(10, 5), carrying: inside)
        #expect(pos(b, "A") == [10, 5])
        #expect(pos(b, "C") == [1000, 1000])
        #expect(b.region(id: id)?.x == -10)
    }

    @Test func 제목_색_변경과_삭제() throws {
        var b = makeBoard()
        let added = b.addRegion(around: ["A"], height: h)
        let id = try #require(added)
        b.updateRegion(id, title: "  새 제목 ", color: "#FFEECC")
        #expect(b.region(id: id)?.title == "새 제목")
        #expect(b.region(id: id)?.color == "#FFEECC")
        b.updateRegion(id, title: .some("   "))
        #expect(b.region(id: id)?.title == nil)
        b.deleteRegions([id])
        #expect(b.regions.isEmpty)
        #expect(b.notes.count == 3) // 노트는 남는다
    }

    @Test func 위치로_영역_찾기() throws {
        var b = makeBoard()
        let added = b.addRegion(around: ["A"], height: h)
        let id = try #require(added)
        #expect(b.regionID(at: Point(50, 10)) == id)
        #expect(b.regionID(at: Point(500, 500)) == nil)
    }

    @Test func 크기_변경은_최소값_이상() throws {
        var b = makeBoard()
        let added = b.addRegion(around: ["A"], height: h)
        let id = try #require(added)
        b.setRegionFrame(id, to: Rect(x: 0, y: 0, w: 5, h: 5))
        #expect(b.region(id: id).map { [$0.w, $0.h] } == [40, 40])
    }
}

@Suite("스타일·프리셋")
struct StyleTests {
    @Test func 개별_스타일은_지정한_항목만() {
        var b = Board(notes: [Note(id: "A", x: 0, y: 0)])
        b.applyOverride(NoteStyleOverride(fill: "#FFEE00"), to: ["A"])
        b.applyOverride(NoteStyleOverride(fontSize: 20), to: ["A"])
        let style = b.resolvedStyle(for: b.notes[0])
        #expect(style.fill == "#FFEE00")
        #expect(style.fontSize == 20)
        #expect(style.border == .none)
    }

    @Test func 프리셋_저장과_적용() throws {
        var b = Board(notes: [Note(id: "A", x: 0, y: 0), Note(id: "B", x: 0, y: 50)])
        b.applyOverride(NoteStyleOverride(fill: "#112233", border: .rounded), to: ["A"])
        #expect(b.savePreset(named: " 제목 ", from: "A") == "제목")
        #expect(b.note(id: "A")?.style == "제목")
        #expect(b.note(id: "A")?.overrides == nil) // 프리셋으로 옮겨짐

        b.applyPreset("제목", to: ["B"])
        #expect(b.resolvedStyle(for: b.note(id: "B")!).fill == "#112233")
        #expect(b.presetNames == ["제목"])
    }

    @Test func 없는_프리셋은_기본_스타일로() {
        var b = Board(notes: [Note(id: "A", x: 0, y: 0, style: "x")])
        b.applyPreset("없음", to: ["A"])
        #expect(b.note(id: "A")?.style == nil)
    }

    @Test func 프리셋을_지워도_모양은_유지() {
        var b = Board(
            styles: ["강조": NoteStyle(fill: "#FF0000", border: .square, fontSize: 18)],
            notes: [Note(id: "A", x: 0, y: 0, style: "강조")]
        )
        let before = b.resolvedStyle(for: b.notes[0])
        b.deletePreset("강조")
        #expect(b.styles.isEmpty)
        #expect(b.notes[0].style == nil)
        #expect(b.resolvedStyle(for: b.notes[0]) == before)
    }
}

@Suite("검색")
struct SearchTests {
    @Test func 대소문자·서식_무시하고_화면_순서로() {
        let b = Board(notes: [
            Note(id: "A", x: 0, y: 100, text: "**Swift**UI 공부"),
            Note(id: "B", x: 0, y: 0, text: "swift 패키지"),
            Note(id: "C", x: 0, y: 50, text: "코틀린"),
        ])
        #expect(b.noteIDs(matching: "SWIFTUI") == ["A"])
        #expect(b.noteIDs(matching: "swift") == ["B", "A"])
        #expect(b.noteIDs(matching: "  ") == [])
        #expect(b.noteIDs(matching: "공부") == ["A"])
    }
}
