import Foundation

/// 플랫폼 독립적인 2D 좌표 타입.
/// (CoreGraphics에 의존하지 않아 다른 언어로 포팅하기 쉽게 유지)
public struct Point: Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static func + (a: Point, b: Point) -> Point { Point(a.x + b.x, a.y + b.y) }
    public static func - (a: Point, b: Point) -> Point { Point(a.x - b.x, a.y - b.y) }
    public static func * (a: Point, s: Double) -> Point { Point(a.x * s, a.y * s) }
}

public struct Rect: Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double
    public var w: Double
    public var h: Double

    public init(x: Double, y: Double, w: Double, h: Double) {
        self.x = x
        self.y = y
        self.w = w
        self.h = h
    }

    public var minX: Double { x }
    public var minY: Double { y }
    public var maxX: Double { x + w }
    public var maxY: Double { y + h }
    public var center: Point { Point(x + w / 2, y + h / 2) }

    public func contains(_ p: Point) -> Bool {
        p.x >= minX && p.x <= maxX && p.y >= minY && p.y <= maxY
    }

    public func intersects(_ other: Rect) -> Bool {
        minX <= other.maxX && other.minX <= maxX && minY <= other.maxY && other.minY <= maxY
    }

    public func union(_ other: Rect) -> Rect {
        let nx = min(minX, other.minX), ny = min(minY, other.minY)
        return Rect(x: nx, y: ny, w: max(maxX, other.maxX) - nx, h: max(maxY, other.maxY) - ny)
    }

    public func insetBy(_ d: Double) -> Rect {
        Rect(x: x + d, y: y + d, w: max(0, w - 2 * d), h: max(0, h - 2 * d))
    }

    /// 중심에서 `target` 방향으로 뻗은 직선이 사각형 테두리와 만나는 점.
    public func boundaryPoint(toward target: Point) -> Point {
        let c = center
        let dx = target.x - c.x, dy = target.y - c.y
        if dx == 0 && dy == 0 { return c }
        let sx = dx == 0 ? Double.infinity : (w / 2) / abs(dx)
        let sy = dy == 0 ? Double.infinity : (h / 2) / abs(dy)
        let s = min(sx, sy)
        return Point(c.x + dx * s, c.y + dy * s)
    }
}

public enum LinkGeometry {
    /// 두 노트 사각형을 잇는 선분. 두 노트 테두리 사이만 그린다.
    /// 노트가 서로 겹쳐서 그릴 선분이 없으면 nil.
    public static func segment(from a: Rect, to b: Rect) -> (start: Point, end: Point)? {
        if a.contains(b.center) || b.contains(a.center) { return nil }
        let start = a.boundaryPoint(toward: b.center)
        let end = b.boundaryPoint(toward: a.center)
        // 테두리끼리 겹친 경우: 시작점이 b 안쪽, 또는 끝점이 a 안쪽에 들어감
        if b.insetBy(0.5).contains(start) || a.insetBy(0.5).contains(end) { return nil }
        return (start, end)
    }

    /// 곡선 연결의 조절점: 두 끝점 중간에서 수직 방향으로 선 길이의 `bend` 만큼 휜다.
    public static func curveControl(start: Point, end: Point, bend: Double = 0.2) -> Point {
        let mx = (start.x + end.x) / 2, my = (start.y + end.y) / 2
        let dx = end.x - start.x, dy = end.y - start.y
        // 왼쪽 수직 방향 (-dy, dx) — 길이 자체가 선 길이라 bend 를 곱하면 된다
        return Point(mx - dy * bend, my + dx * bend)
    }

    /// 점 `p` 에서 연결선(직선 또는 곡선)까지의 가장 가까운 거리.
    public static func distance(from p: Point, start: Point, end: Point, curved: Bool) -> Double {
        if !curved { return distanceToSegment(p, start, end) }
        // 2차 베지어를 짧은 선분 24개로 나눠 잰다 (탭 판정에는 충분히 정확)
        let c = curveControl(start: start, end: end)
        var best = Double.infinity
        var prev = start
        for i in 1...24 {
            let t = Double(i) / 24, u = 1 - t
            let q = Point(u * u * start.x + 2 * u * t * c.x + t * t * end.x,
                          u * u * start.y + 2 * u * t * c.y + t * t * end.y)
            best = min(best, distanceToSegment(p, prev, q))
            prev = q
        }
        return best
    }

    /// `p` 에서 `tolerance` 안에 있는 연결선 중 가장 가까운 것의 ID. 노트 사각형은 `rects`(노트 ID → 사각형).
    public static func hitLink(at p: Point, links: [Link], rects: [String: Rect], tolerance: Double) -> String? {
        var best: (id: String, d: Double)?
        for link in links {
            guard let a = rects[link.from], let b = rects[link.to],
                  let seg = segment(from: a, to: b) else { continue }
            let d = distance(from: p, start: seg.start, end: seg.end, curved: link.isCurved)
            if d <= tolerance, d < (best?.d ?? .infinity) { best = (link.id, d) }
        }
        return best?.id
    }

    static func distanceToSegment(_ p: Point, _ a: Point, _ b: Point) -> Double {
        let dx = b.x - a.x, dy = b.y - a.y
        let len2 = dx * dx + dy * dy
        var t = len2 == 0 ? 0 : ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2
        t = max(0, min(1, t))
        let qx = a.x + t * dx - p.x, qy = a.y + t * dy - p.y
        return (qx * qx + qy * qy).squareRoot()
    }

    /// 선분 끝(`tip`)에 그릴 화살촉의 두 날개 끝점.
    public static func arrowHead(tip: Point, from tail: Point, length: Double = 9, spread: Double = 0.45)
        -> (Point, Point)
    {
        let dx = tip.x - tail.x, dy = tip.y - tail.y
        let len = (dx * dx + dy * dy).squareRoot()
        guard len > 0 else { return (tip, tip) }
        let ux = dx / len, uy = dy / len
        let c = cos(spread), s = sin(spread)
        // 진행 방향을 ±spread 라디안 회전한 뒤 뒤쪽으로 length만큼
        let l = Point(tip.x - length * (ux * c - uy * s), tip.y - length * (uy * c + ux * s))
        let r = Point(tip.x - length * (ux * c + uy * s), tip.y - length * (uy * c - ux * s))
        return (l, r)
    }
}
