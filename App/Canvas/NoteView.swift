import ImageIO
import ScatterCore
import SwiftUI

/// 노트의 겉모양(배경, 테두리, 선택 표시, 이미지). 안쪽 글자는 보기용 Text 또는 편집기.
struct NoteChrome<Content: View>: View {
    let style: NoteStyle
    let width: Double
    var image: CGImage?
    var isSelected = false
    var isDropTarget = false
    /// 글자 칸을 그릴지 (이미지 노트에서 글자가 없으면 이미지만)
    var showsText = true
    /// 화면에서만: 테두리·배경이 없는 기본 노트에 옅은 바탕을 깔아 "노트"인 게 보이게 (내보내기에는 안 그림)
    var plainHint = false
    @ViewBuilder let content: () -> Content

    /// 타원·구름은 가장자리가 둥글어서 글자를 안쪽으로 더 들인다
    private var insets: EdgeInsets {
        switch style.border {
        case .ellipse: EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)
        case .cloud: EdgeInsets(top: 14, leading: 20, bottom: 14, trailing: 20)
        case .sticky: EdgeInsets(top: 10, leading: 10, bottom: 12, trailing: 10)
        default: EdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6)
        }
    }

    var body: some View {
        let font = NoteFonts.font(style.font, size: CGFloat(style.fontSize))
        let textColor: Color = Color.noteText(style.textColor, fill: style.fill)
        let fillColor: Color = Color(hex: style.fill) ?? Color.clear
        let strokeColor: Color = Color(hex: style.stroke) ?? Color.secondary
        let shape = NoteShape(border: style.border)
        let lineWidth = CGFloat(style.borderWidth)
        let strokeStyle = StrokeStyle(lineWidth: lineWidth, dash: style.border == .dashed ? [6, 4] : [])
        let hasStroke = style.border != .none && style.border != .sticky
        let textWidth: CGFloat = max(CGFloat(width) - insets.leading - insets.trailing, 1)
        let (hAlign, textAlign): (HorizontalAlignment, TextAlignment) = switch style.align {
        case .leading: (.leading, .leading)
        case .center: (.center, .center)
        case .trailing: (.trailing, .trailing)
        }

        return VStack(alignment: hAlign, spacing: 0) {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: CGFloat(width))
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            }
            if showsText {
                content()
                    .font(font)
                    .foregroundStyle(textColor)
                    .multilineTextAlignment(textAlign)
                    .frame(width: textWidth, alignment: Alignment(horizontal: hAlign, vertical: .center))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(insets)
            }
        }
        .frame(width: CGFloat(width), alignment: Alignment(horizontal: hAlign, vertical: .top))
        .background {
            if plainHint, style.border == .none, Color.isLight(hex: style.fill) == nil {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.primary.opacity(0.07))
            }
        }
        .background {
            shape.fill(fillColor)
                .shadow(color: style.border == .sticky ? .black.opacity(0.22) : .clear, radius: 3, x: 1, y: 2)
        }
        .overlay { if hasStroke { shape.stroke(strokeColor, style: strokeStyle) } }
        .overlay {
            if isSelected || isDropTarget {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: isDropTarget ? [5, 3] : []))
                    .padding(-3)
            }
        }
        .contentShape(Rectangle())
    }
}

/// 보기 전용 노트 (보드 화면과 PNG·PDF 내보내기에서 사용).
struct NoteView: View {
    let note: Note
    let style: NoteStyle
    var asset: ImageAsset?
    var isSelected = false
    var isDropTarget = false
    var plainHint = false

    var body: some View {
        let image = note.image.flatMap { key in asset.flatMap { ImageCache.shared.image(key: key, asset: $0) } }
        NoteChrome(
            style: style,
            width: note.w,
            image: image,
            isSelected: isSelected,
            isDropTarget: isDropTarget,
            showsText: image == nil || !note.text.isEmpty,
            plainHint: plainHint
        ) {
            Text(NoteMarkup.attributed(note.text))
        }
    }
}

enum NoteMarkup {
    /// `**굵게**`, `*기울임*`, `~~취소선~~` 을 마크다운 인라인 문법으로 해석.
    /// `{#RRGGBB}…{/}` 은 그 부분 글자색.
    static func attributed(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        var out = AttributedString()
        for run in InlineColor.runs(text) {
            var part = (try? AttributedString(markdown: run.text, options: options)) ?? AttributedString(run.text)
            if let hex = run.color, let color = Color(hex: hex) { part.foregroundColor = color }
            out += part
        }
        return out
    }
}

/// 노트 테두리 모양
struct NoteShape: Shape {
    let border: NoteBorder

    func path(in rect: CGRect) -> Path {
        switch border {
        case .none, .square, .dashed: Rectangle().path(in: rect)
        case .rounded: RoundedRectangle(cornerRadius: 8, style: .continuous).path(in: rect)
        case .sticky: RoundedRectangle(cornerRadius: 2, style: .continuous).path(in: rect)
        case .ellipse: Ellipse().path(in: rect)
        case .cloud: CloudShape().path(in: rect)
        }
    }
}

/// 뭉게구름: 타원 둘레를 따라 바깥으로 볼록한 곡선을 이어 그린다.
struct CloudShape: Shape {
    func path(in r: CGRect) -> Path {
        let bumps = max(8, Int((r.width + r.height) / 26))
        let cx = r.midX, cy = r.midY
        let rx = r.width / 2 * 0.84, ry = r.height / 2 * 0.78
        func point(_ t: Double, _ k: Double) -> CGPoint {
            CGPoint(x: cx + rx * k * cos(t), y: cy + ry * k * sin(t))
        }
        var p = Path()
        p.move(to: point(0, 1))
        for i in 1...bumps {
            let t0 = Double(i - 1) / Double(bumps) * 2 * .pi
            let t1 = Double(i) / Double(bumps) * 2 * .pi
            p.addQuadCurve(to: point(t1, 1), control: point((t0 + t1) / 2, 1.34))
        }
        p.closeSubpath()
        return p
    }
}

/// 이미지 노트 그림 캐시 (같은 이미지를 매번 다시 풀지 않도록)
@MainActor
final class ImageCache {
    static let shared = ImageCache()
    private var images: [String: (data: Data, image: CGImage)] = [:]

    func image(key: String, asset: ImageAsset) -> CGImage? {
        if let hit = images[key], hit.data == asset.data { return hit.image }
        guard let source = CGImageSourceCreateWithData(asset.data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        if images.count > 200 { images.removeAll() }
        images[key] = (asset.data, image)
        return image
    }
}
