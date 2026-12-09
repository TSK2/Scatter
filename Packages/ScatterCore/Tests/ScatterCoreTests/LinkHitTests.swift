import Testing
@testable import ScatterCore

@Suite("연결선 탭 판정·선 하나 고치기")
struct LinkHitTests {
    // A(0,0,100x40) ── B(300,0,100x40): 직선은 y=20, x 100…300
    private let rects = [
        "A": Rect(x: 0, y: 0, w: 100, h: 40),
        "B": Rect(x: 300, y: 0, w: 100, h: 40),
        "C": Rect(x: 0, y: 300, w: 100, h: 40),
    ]

    @Test func 직선_근처를_누르면_그_선이_잡힌다() {
        let links = [Link(id: "L1", from: "A", to: "B")]
        #expect(LinkGeometry.hitLink(at: Point(200, 26), links: links, rects: rects, tolerance: 10) == "L1")
        #expect(LinkGeometry.hitLink(at: Point(200, 45), links: links, rects: rects, tolerance: 10) == nil)
        // 선분 끝 밖(노트 안쪽)은 잡지 않음
        #expect(LinkGeometry.hitLink(at: Point(50, 20), links: links, rects: rects, tolerance: 10) == nil)
    }

    @Test func 곡선은_휜_자리를_눌러야_잡힌다() {
        var link = Link(id: "L1", from: "A", to: "B")
        link.curved = true
        // 조절점이 위쪽(-y)으로 휜다 → 곡선 가운데는 y ≈ 20 - 200*0.2/2 = 0
        let seg = LinkGeometry.segment(from: rects["A"]!, to: rects["B"]!)!
        let c = LinkGeometry.curveControl(start: seg.start, end: seg.end)
        let mid = Point((seg.start.x + 2 * c.x + seg.end.x) / 4, (seg.start.y + 2 * c.y + seg.end.y) / 4)
        #expect(LinkGeometry.hitLink(at: mid, links: [link], rects: rects, tolerance: 6) == "L1")
        #expect(LinkGeometry.hitLink(at: Point(200, 20), links: [link], rects: rects, tolerance: 6) == nil)
    }

    @Test func 겹친_곳에서는_더_가까운_선() {
        let links = [Link(id: "AB", from: "A", to: "B"), Link(id: "AC", from: "A", to: "C")]
        #expect(LinkGeometry.hitLink(at: Point(60, 120), links: links, rects: rects, tolerance: 12) == "AC")
        #expect(LinkGeometry.hitLink(at: Point(150, 22), links: links, rects: rects, tolerance: 12) == "AB")
    }

    @Test func 선_하나만_모양을_바꾸고_지운다() {
        var board = Board(notes: [Note(id: "A", x: 0, y: 0), Note(id: "B", x: 300, y: 0), Note(id: "C", x: 0, y: 300)])
        board.toggleLink(between: "A", and: "B")
        board.toggleLink(between: "A", and: "C")
        let ab = board.link(between: "A", and: "B")!.id
        let changed = board.setLinkStyle(linkIDs: [ab], kind: .solid, width: 3, curved: true)
        #expect(changed == 1)
        #expect(board.link(between: "A", and: "B")!.kind == .solid)
        #expect(board.link(between: "A", and: "C")!.kind == .dotted, "다른 선은 그대로")
        let again = board.setLinkStyle(linkIDs: [ab], kind: .solid)
        #expect(again == 0, "같은 값이면 바뀐 것 없음")
        let deleted = board.deleteLink(id: ab)
        #expect(deleted)
        #expect(board.links.count == 1)
        #expect(board.notes.count == 3, "노트는 남음")
    }
}
