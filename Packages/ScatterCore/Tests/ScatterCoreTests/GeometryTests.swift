import Testing
@testable import ScatterCore

@Suite("기하")
struct GeometryTests {
    let box = Rect(x: 0, y: 0, w: 100, h: 40) // 중심 (50, 20)

    @Test func 오른쪽_방향_테두리점() {
        #expect(box.boundaryPoint(toward: Point(500, 20)) == Point(100, 20))
    }

    @Test func 위쪽_방향_테두리점() {
        #expect(box.boundaryPoint(toward: Point(50, -300)) == Point(50, 0))
    }

    @Test func 대각선은_먼저_닿는_변() {
        // 기울기 1 → 위/아래 변(높이 20)에 먼저 닿음
        #expect(box.boundaryPoint(toward: Point(150, 120)) == Point(70, 40))
    }

    @Test func 떨어진_두_노트_선분() throws {
        let other = Rect(x: 200, y: 0, w: 100, h: 40)
        let seg = try #require(LinkGeometry.segment(from: box, to: other))
        #expect(seg.start == Point(100, 20))
        #expect(seg.end == Point(200, 20))
    }

    @Test func 겹친_노트는_선분_없음() {
        let overlapping = Rect(x: 30, y: 10, w: 100, h: 40)
        #expect(LinkGeometry.segment(from: box, to: overlapping) == nil)
    }

    @Test func 화살촉은_끝점_뒤쪽에_대칭() {
        let (l, r) = LinkGeometry.arrowHead(tip: Point(100, 0), from: Point(0, 0), length: 10)
        #expect(l.x < 100 && r.x < 100)
        #expect(abs(l.x - r.x) < 1e-9)
        #expect(abs(l.y + r.y) < 1e-9)
    }

    @Test func 합집합() {
        let u = box.union(Rect(x: -10, y: 30, w: 20, h: 50))
        #expect(u == Rect(x: -10, y: 0, w: 110, h: 80))
    }
}
