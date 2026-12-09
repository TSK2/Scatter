import CoreGraphics
import CoreText
import Foundation
import ImageIO
import QuickLookThumbnailing
import ScatterCore

/// 문서 목록(파일 앱·문서 선택 화면)에서 `.scatter` 파일을 보드 그림으로 보여 주는 Quick Look 썸네일 확장.
/// `.scatter` 는 글자(JSON) 파일이라 이 확장이 없으면 시스템이 글자를 그대로 미리보기로 보여 준다.
/// 앱 없이 따로 실행되므로 SwiftUI 대신 CoreGraphics·CoreText 로 가볍게 그린다.
final class ThumbnailProvider: QLThumbnailProvider {
    override func provideThumbnail(
        for request: QLFileThumbnailRequest,
        _ handler: @escaping (QLThumbnailReply?, Error?) -> Void
    ) {
        do {
            let data = try Data(contentsOf: request.fileURL)
            let board = try BoardCodec.decode(data).board
            let drawing = BoardDrawing(board: board)
            let content = drawing.contentSize
            let maxSize = request.maximumSize
            let scale = min(maxSize.width / content.width, maxSize.height / content.height)
            let size = CGSize(width: max(1, content.width * scale), height: max(1, content.height * scale))
            handler(QLThumbnailReply(contextSize: size) { ctx in
                drawing.draw(in: ctx, size: size, scale: scale)
                return true
            }, nil)
        } catch {
            handler(nil, error)
        }
    }
}

/// 보드 한 장 그리기 (썸네일용으로 단순화: 글자 높이는 CoreText 로 어림)
struct BoardDrawing {
    let board: Board
    let margin = 24.0
    private let heights: [String: Double]
    private let bounds: Rect

    init(board: Board) {
        self.board = board
        var h: [String: Double] = [:]
        for note in board.notes {
            let style = board.resolvedStyle(for: note)
            var height = 12.0
            if let key = note.image, let asset = board.assets[key] { height += note.w * asset.aspect }
            if !note.text.isEmpty || note.image == nil {
                height += Self.textHeight(Board.plainText(note.text), width: note.w - 12, style: style)
            }
            h[note.id] = max(height, style.fontSize * 1.3 + 12)
        }
        heights = h
        bounds = board.contentBounds(height: { h[$0] ?? 30 }) ?? Rect(x: 0, y: 0, w: 400, h: 300)
    }

    var contentSize: CGSize {
        // 너무 길쭉하면 목록에서 알아보기 어려우니 가로:세로를 1:2 ~ 2:1 사이로
        var w = bounds.w + margin * 2, h = bounds.h + margin * 2
        w = max(w, h / 2); h = max(h, w / 2)
        return CGSize(width: w, height: h)
    }

    func draw(in ctx: CGContext, size: CGSize, scale: CGFloat) {
        // 위쪽이 0 인 좌표로 바꾼다
        ctx.translateBy(x: 0, y: size.height)
        ctx.scaleBy(x: 1, y: -1)
        ctx.setFillColor(Self.cg(board.settings.background) ?? CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(origin: .zero, size: size))
        ctx.scaleBy(x: scale, y: scale)
        let content = contentSize
        ctx.translateBy(x: -bounds.x + (content.width - bounds.w) / 2, y: -bounds.y + (content.height - bounds.h) / 2)

        let darkBoard = board.settings.background.map { !Self.isLight($0) } ?? false
        let ink = darkBoard ? CGColor(red: 0.93, green: 0.93, blue: 0.95, alpha: 1) : CGColor(red: 0.12, green: 0.12, blue: 0.14, alpha: 1)

        for region in board.regions {
            let r = CGRect(x: region.x, y: region.y, width: region.w, height: region.h)
            ctx.setFillColor((Self.cg(region.color) ?? ink).copy(alpha: 0.7) ?? ink)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: 12, cornerHeight: 12, transform: nil))
            ctx.fillPath()
        }

        let rects = Dictionary(uniqueKeysWithValues: board.notes.map {
            ($0.id, Rect(x: $0.x, y: $0.y, w: $0.w, h: heights[$0.id] ?? 30))
        })
        for link in board.links {
            guard let a = rects[link.from], let b = rects[link.to],
                  let seg = LinkGeometry.segment(from: a, to: b) else { continue }
            ctx.setStrokeColor(Self.cg(link.color) ?? ink.copy(alpha: 0.6) ?? ink)
            ctx.setLineWidth(link.lineWidth)
            ctx.setLineCap(.round)
            switch link.kind {
            case .dotted: ctx.setLineDash(phase: 0, lengths: [0.1, link.lineWidth * 2.7])
            case .dashed: ctx.setLineDash(phase: 0, lengths: [link.lineWidth * 4, link.lineWidth * 3])
            case .solid: ctx.setLineDash(phase: 0, lengths: [])
            }
            ctx.move(to: CGPoint(x: seg.start.x, y: seg.start.y))
            if link.isCurved {
                let c = LinkGeometry.curveControl(start: seg.start, end: seg.end)
                ctx.addQuadCurve(to: CGPoint(x: seg.end.x, y: seg.end.y), control: CGPoint(x: c.x, y: c.y))
            } else {
                ctx.addLine(to: CGPoint(x: seg.end.x, y: seg.end.y))
            }
            ctx.strokePath()
        }
        ctx.setLineDash(phase: 0, lengths: [])

        for note in board.notes {
            guard let rr = rects[note.id] else { continue }
            let r = CGRect(x: rr.x, y: rr.y, width: rr.w, height: rr.h)
            let style = board.resolvedStyle(for: note)
            let path: CGPath = switch style.border {
            case .ellipse, .cloud: CGPath(ellipseIn: r, transform: nil)
            case .rounded: CGPath(roundedRect: r, cornerWidth: 8, cornerHeight: 8, transform: nil)
            default: CGPath(rect: r, transform: nil)
            }
            if let fill = Self.cg(style.fill), fill.alpha > 0.01 {
                ctx.setFillColor(fill); ctx.addPath(path); ctx.fillPath()
            }
            if style.border != .none, style.border != .sticky, let stroke = Self.cg(style.stroke) ?? Optional(ink.copy(alpha: 0.5) ?? ink) {
                ctx.setStrokeColor(stroke)
                ctx.setLineWidth(style.borderWidth)
                if style.border == .dashed { ctx.setLineDash(phase: 0, lengths: [6, 4]) }
                ctx.addPath(path); ctx.strokePath()
                ctx.setLineDash(phase: 0, lengths: [])
            }
            var top = r.minY
            if let key = note.image, let asset = board.assets[key],
               let src = CGImageSourceCreateWithData(asset.data as CFData, nil),
               let img = CGImageSourceCreateImageAtIndex(src, 0, nil)
            {
                let ih = note.w * asset.aspect
                let ir = CGRect(x: r.minX, y: top, width: r.width, height: ih)
                // 위쪽이 0 인 좌표라 그림은 뒤집어 그린다
                ctx.saveGState()
                ctx.translateBy(x: 0, y: ir.maxY + ir.minY)
                ctx.scaleBy(x: 1, y: -1)
                ctx.draw(img, in: ir)
                ctx.restoreGState()
                top += ih
            }
            let text = Board.plainText(note.text)
            guard !text.isEmpty else { continue }
            let fillLight = Self.cg(style.fill).map { $0.alpha > 0.5 && Self.luminance($0) > 0.6 }
            let color = Self.cg(style.textColor)
                ?? (fillLight == true ? CGColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1) : ink)
            drawText(text, in: CGRect(x: r.minX + 6, y: top + 6, width: r.width - 12, height: r.maxY - top - 6),
                     style: style, color: color, ctx: ctx)
        }
    }

    private func drawText(_ text: String, in rect: CGRect, style: NoteStyle, color: CGColor, ctx: CGContext) {
        let attr = NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): Self.font(style),
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ])
        let setter = CTFramesetterCreateWithAttributedString(attr)
        ctx.saveGState()
        // CoreText 는 아래쪽이 0 인 좌표를 쓴다 → 글상자만 다시 뒤집는다
        ctx.translateBy(x: rect.minX, y: rect.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textMatrix = .identity
        let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0),
                                             CGPath(rect: CGRect(origin: .zero, size: rect.size), transform: nil), nil)
        CTFrameDraw(frame, ctx)
        ctx.restoreGState()
    }

    // MARK: - 도우미

    static func font(_ style: NoteStyle) -> CTFont {
        let size = CGFloat(style.fontSize)
        switch style.font {
        case NoteFont.mono: return CTFontCreateWithName("Menlo" as CFString, size, nil)
        case NoteFont.serif: return CTFontCreateWithName("Georgia" as CFString, size, nil)
        case NoteFont.system, NoteFont.rounded:
            return CTFontCreateUIFontForLanguage(.system, size, nil) ?? CTFontCreateWithName("Helvetica" as CFString, size, nil)
        default: return CTFontCreateWithName(style.font as CFString, size, nil)
        }
    }

    static func textHeight(_ text: String, width: Double, style: NoteStyle) -> Double {
        guard !text.isEmpty else { return style.fontSize * 1.3 }
        let attr = NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font(style),
        ])
        let setter = CTFramesetterCreateWithAttributedString(attr)
        let fit = CTFramesetterSuggestFrameSizeWithConstraints(
            setter, CFRange(location: 0, length: 0), nil,
            CGSize(width: max(width, 10), height: .greatestFiniteMagnitude), nil)
        return Double(ceil(fit.height))
    }

    static func cg(_ hex: String?) -> CGColor? {
        guard var s = hex?.trimmingCharacters(in: .whitespaces), s.hasPrefix("#") else { return nil }
        s.removeFirst()
        guard s.count == 6 || s.count == 8, let v = UInt64(s, radix: 16) else { return nil }
        let a8 = s.count == 8
        let r = Double((v >> (a8 ? 24 : 16)) & 0xFF) / 255
        let g = Double((v >> (a8 ? 16 : 8)) & 0xFF) / 255
        let b = Double((v >> (a8 ? 8 : 0)) & 0xFF) / 255
        let a = a8 ? Double(v & 0xFF) / 255 : 1
        return CGColor(red: r, green: g, blue: b, alpha: a)
    }

    static func luminance(_ c: CGColor) -> Double {
        guard let p = c.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)?.components,
              p.count >= 3 else { return 1 }
        return 0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2]
    }

    static func isLight(_ hex: String) -> Bool {
        cg(hex).map { luminance($0) > 0.6 } ?? true
    }
}
