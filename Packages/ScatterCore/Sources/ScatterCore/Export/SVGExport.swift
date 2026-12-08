import Foundation

/// 보드를 SVG 문서로 만든다. 플랫폼 독립 (다른 플랫폼 구현도 그대로 쓸 수 있도록 Foundation만 사용).
///
/// 노트 글자는 자동 줄바꿈을 위해 `<foreignObject>` 안의 HTML로 넣는다.
/// (브라우저·Figma·Inkscape 1.x 에서 열림. 오래된 편집기는 foreignObject 를 무시할 수 있다)
public enum SVGExport {
    public static func render(_ board: Board, height: (String) -> Double, margin: Double = 24) -> String? {
        guard let bounds = board.contentBounds(height: height) else { return nil }
        let ox = -bounds.x + margin, oy = -bounds.y + margin
        let width = bounds.w + margin * 2, totalHeight = bounds.h + margin * 2

        var out = """
        <?xml version="1.0" encoding="UTF-8"?>
        <svg xmlns="http://www.w3.org/2000/svg" width="\(n(width))" height="\(n(totalHeight))" \
        viewBox="0 0 \(n(width)) \(n(totalHeight))">
        <title>\(escape(board.meta.title))</title>
        <defs>
        <marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" \
        orient="auto-start-reverse"><path d="M1,1 L9,5 L1,9" fill="none" stroke="#8A8A8E" stroke-width="1.5"/></marker>
        </defs>
        <rect width="100%" height="100%" fill="#FFFFFF"/>

        """

        for r in board.regions {
            out += "<rect x=\"\(n(r.x + ox))\" y=\"\(n(r.y + oy))\" width=\"\(n(r.w))\" height=\"\(n(r.h))\" "
            out += "rx=\"12\" fill=\"\(color(r.color, fallback: "#E8F0FE"))\" fill-opacity=\"0.6\"/>\n"
            if let title = r.title {
                out += "<text x=\"\(n(r.x + ox + 8))\" y=\"\(n(r.y + oy + 18))\" font-family=\"-apple-system, sans-serif\" "
                out += "font-size=\"11\" font-weight=\"600\" fill=\"#6E6E73\">\(escape(title))</text>\n"
            }
        }

        var rects: [String: Rect] = [:]
        for note in board.notes where rects[note.id] == nil {
            rects[note.id] = Rect(x: note.x + ox, y: note.y + oy, w: note.w, h: height(note.id))
        }
        for link in board.links {
            guard let a = rects[link.from], let b = rects[link.to],
                  let seg = LinkGeometry.segment(from: a, to: b) else { continue }
            out += "<line x1=\"\(n(seg.start.x))\" y1=\"\(n(seg.start.y))\" x2=\"\(n(seg.end.x))\" y2=\"\(n(seg.end.y))\" "
            out += "stroke=\"#8A8A8E\" stroke-width=\"1.5\" stroke-linecap=\"round\""
            if link.kind == .dotted { out += " stroke-dasharray=\"0.1 4\"" }
            if link.arrow == .forward || link.arrow == .both { out += " marker-end=\"url(#arrow)\"" }
            if link.arrow == .backward || link.arrow == .both { out += " marker-start=\"url(#arrow)\"" }
            out += "/>\n"
        }

        for note in board.notes {
            guard let r = rects[note.id] else { continue }
            let style = board.resolvedStyle(for: note)
            if style.border != .none || !isTransparent(style.fill) {
                let rx = style.border == .rounded ? 8 : (style.border == .cloud ? r.h / 2 : 0)
                out += "<rect x=\"\(n(r.x))\" y=\"\(n(r.y))\" width=\"\(n(r.w))\" height=\"\(n(r.h))\" rx=\"\(n(rx))\" "
                out += "fill=\"\(color(style.fill, fallback: "none"))\""
                if style.border != .none { out += " stroke=\"\(color(style.stroke, fallback: "#8A8A8E"))\"" }
                out += "/>\n"
            }
            out += "<foreignObject x=\"\(n(r.x))\" y=\"\(n(r.y))\" width=\"\(n(r.w))\" height=\"\(n(r.h))\">"
            out += "<div xmlns=\"http://www.w3.org/1999/xhtml\" style=\"padding:6px;"
            out += "font:\(n(style.fontSize))px -apple-system, 'Apple SD Gothic Neo', sans-serif;"
            out += "color:\(color(style.textColor, fallback: "#1F1F1F"));white-space:pre-wrap;word-wrap:break-word\">"
            out += markup(note.text)
            out += "</div></foreignObject>\n"
        }

        out += "</svg>\n"
        return out
    }

    // MARK: - 도우미

    /// 숫자를 짧게 (정수면 소수점 없이)
    static func n(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }

    static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }

    /// `**굵게**` `*기울임*` `~~취소선~~` → HTML 태그 (먼저 이스케이프한 뒤 변환)
    static func markup(_ text: String) -> String {
        var s = escape(text)
        let rules: [(String, String)] = [
            (#"\*\*(.+?)\*\*"#, "<b>$1</b>"),
            (#"~~(.+?)~~"#, "<s>$1</s>"),
            (#"\*(.+?)\*"#, "<i>$1</i>"),
        ]
        for (pattern, template) in rules {
            guard let re = try? NSRegularExpression(pattern: pattern) else { continue }
            s = re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
        }
        return s
    }

    static func color(_ hex: String, fallback: String) -> String {
        let ok = hex.range(of: #"^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$"#, options: .regularExpression) != nil
        return ok ? hex : fallback
    }

    static func isTransparent(_ hex: String) -> Bool {
        hex.isEmpty || (hex.count == 9 && hex.hasSuffix("00"))
    }
}
