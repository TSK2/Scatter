import ScatterCore
import SwiftUI

/// SwiftUI의 `Link`(하이퍼링크 뷰)와 이름이 겹치므로 앱 안에서는 이 별칭을 쓴다.
typealias BoardLink = ScatterCore.Link

/// 모든 연결선을 Canvas 하나에 그린다 (선마다 뷰를 만들지 않음 → 가벼움).
struct LinkLayer: View {
    let links: [BoardLink]
    /// 노트 ID → 화면 좌표 사각형
    let screenRects: [String: CGRect]
    let zoom: CGFloat

    var body: some View {
        Canvas { ctx, _ in
            let color = GraphicsContext.Shading.color(.secondary)
            let width = max(1, 1.5 * zoom)

            for link in links {
                guard let a = screenRects[link.from], let b = screenRects[link.to],
                      let seg = LinkGeometry.segment(from: a.rect, to: b.rect)
                else { continue }

                var line = Path()
                line.move(to: seg.start.cg)
                line.addLine(to: seg.end.cg)
                let dash: [CGFloat] = link.kind == .dotted ? [0.1, 4 * max(zoom, 0.5)] : []
                ctx.stroke(line, with: color, style: StrokeStyle(lineWidth: width, lineCap: .round, dash: dash))

                if link.arrow == .forward || link.arrow == .both {
                    drawArrow(ctx, tip: seg.end, tail: seg.start, color: color, width: width)
                }
                if link.arrow == .backward || link.arrow == .both {
                    drawArrow(ctx, tip: seg.start, tail: seg.end, color: color, width: width)
                }
            }
        }
    }

    private func drawArrow(
        _ ctx: GraphicsContext, tip: Point, tail: Point, color: GraphicsContext.Shading, width: CGFloat
    ) {
        let (l, r) = LinkGeometry.arrowHead(tip: tip, from: tail, length: 9 * max(zoom, 0.5))
        var head = Path()
        head.move(to: l.cg)
        head.addLine(to: tip.cg)
        head.addLine(to: r.cg)
        ctx.stroke(head, with: color, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
}

extension Point {
    var cg: CGPoint { CGPoint(x: x, y: y) }
}

extension CGRect {
    var rect: Rect { Rect(x: minX, y: minY, w: width, h: height) }
}
