import ScatterCore
import SwiftUI

/// SwiftUI의 `Link`(하이퍼링크 뷰)와 이름이 겹치므로 앱 안에서는 이 별칭을 쓴다.
typealias BoardLink = ScatterCore.Link

/// 모든 연결선을 Canvas 하나에 그린다 (선마다 뷰를 만들지 않음 → 가벼움).
/// 점선·파선·실선, 색, 굵기, 곡선, 화살표를 지원한다.
struct LinkLayer: View {
    let links: [BoardLink]
    /// 노트 ID → 화면 좌표 사각형
    let screenRects: [String: CGRect]
    let zoom: CGFloat
    /// 탭해서 고른 연결선 (파란 띠로 강조)
    var selectedID: String?

    var body: some View {
        Canvas { ctx, _ in
            for link in links {
                guard let a = screenRects[link.from], let b = screenRects[link.to],
                      let seg = LinkGeometry.segment(from: a.rect, to: b.rect)
                else { continue }

                // 기본 색은 글자색 기준 반투명 → 다크 모드에서도 잘 보인다 (사용자 테스트: 점선이 흐림)
                let color = GraphicsContext.Shading.color(Color(hex: link.color ?? "") ?? Color.primary.opacity(0.55))
                var width = max(0.75, CGFloat(link.lineWidth) * zoom)
                // 점선은 점 지름이 곧 굵기라 너무 작아지지 않게
                if link.kind == .dotted { width = max(width, 2 * min(zoom, 1)) }
                let dash: [CGFloat] = switch link.kind {
                case .dotted: [0.1, width * 2.7]
                case .dashed: [width * 4, width * 3]
                case .solid: []
                }

                var line = Path()

                line.move(to: seg.start.cg)
                // 화살촉 방향: 곡선이면 조절점에서 끝점으로 향한다
                var tailForEnd = seg.start, tailForStart = seg.end
                if link.isCurved {
                    let c = LinkGeometry.curveControl(start: seg.start, end: seg.end)
                    line.addQuadCurve(to: seg.end.cg, control: c.cg)
                    tailForEnd = c
                    tailForStart = c
                } else {
                    line.addLine(to: seg.end.cg)
                }
                if link.id == selectedID {
                    ctx.stroke(line, with: .color(.accentColor.opacity(0.35)),
                               style: StrokeStyle(lineWidth: width + 10, lineCap: .round))
                }
                ctx.stroke(line, with: color, style: StrokeStyle(lineWidth: width, lineCap: .round, dash: dash))

                if link.arrow == .forward || link.arrow == .both {
                    drawArrow(ctx, tip: seg.end, tail: tailForEnd, color: color, width: width)
                }
                if link.arrow == .backward || link.arrow == .both {
                    drawArrow(ctx, tip: seg.start, tail: tailForStart, color: color, width: width)
                }
            }
        }
    }

    private func drawArrow(
        _ ctx: GraphicsContext, tip: Point, tail: Point, color: GraphicsContext.Shading, width: CGFloat
    ) {
        let length = max(9 * max(zoom, 0.5), width * 4)
        let (l, r) = LinkGeometry.arrowHead(tip: tip, from: tail, length: length)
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
