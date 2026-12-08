import CoreGraphics
import ScatterCore

/// 캔버스 시점. 화면 좌표 = 화면 중심 + pan + 캔버스 좌표 × zoom
struct Camera: Equatable {
    static let minZoom: CGFloat = 0.1
    static let maxZoom: CGFloat = 4

    var pan: CGSize = .zero
    var zoom: CGFloat = 1

    static func clamp(_ z: CGFloat) -> CGFloat { min(max(z, minZoom), maxZoom) }

    func toScreen(_ p: Point, viewSize: CGSize) -> CGPoint {
        CGPoint(
            x: viewSize.width / 2 + pan.width + p.x * zoom,
            y: viewSize.height / 2 + pan.height + p.y * zoom
        )
    }

    func toScreen(_ r: Rect, viewSize: CGSize) -> CGRect {
        let o = toScreen(Point(r.x, r.y), viewSize: viewSize)
        return CGRect(x: o.x, y: o.y, width: r.w * zoom, height: r.h * zoom)
    }

    func toCanvas(_ s: CGPoint, viewSize: CGSize) -> Point {
        Point(
            Double((s.x - viewSize.width / 2 - pan.width) / zoom),
            Double((s.y - viewSize.height / 2 - pan.height) / zoom)
        )
    }

    /// 화면의 `anchor` 지점이 가리키는 캔버스 위치를 고정한 채 확대/축소.
    func zoomed(to newZoom: CGFloat, around anchor: CGPoint, viewSize: CGSize) -> Camera {
        let z = Camera.clamp(newZoom)
        let c = toCanvas(anchor, viewSize: viewSize)
        return Camera(
            pan: CGSize(
                width: anchor.x - viewSize.width / 2 - c.x * z,
                height: anchor.y - viewSize.height / 2 - c.y * z
            ),
            zoom: z
        )
    }

    /// `bounds` 전체가 화면에 들어오도록 맞춘 카메라. 100%보다 크게 확대하지는 않는다.
    static func fitting(_ bounds: Rect, in viewSize: CGSize, margin: CGFloat = 40) -> Camera {
        guard bounds.w > 0, bounds.h > 0, viewSize.width > 0, viewSize.height > 0 else { return Camera() }
        let zx = (viewSize.width - margin * 2) / bounds.w
        let zy = (viewSize.height - margin * 2) / bounds.h
        let zoom = clamp(min(zx, zy, 1))
        let c = bounds.center
        return Camera(pan: CGSize(width: -c.x * zoom, height: -c.y * zoom), zoom: zoom)
    }
}
