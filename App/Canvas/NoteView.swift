import ScatterCore
import SwiftUI

/// 노트 하나 (보기 전용). 편집은 M2에서 NSTextView / UITextView 로 교체 예정.
struct NoteView: View {
    static let padding: CGFloat = 6

    let note: Note
    let style: NoteStyle

    var body: some View {
        let font = Font.system(size: CGFloat(style.fontSize))
        let textColor: Color = Color(hex: style.textColor) ?? Color.primary
        let fillColor: Color = Color(hex: style.fill) ?? Color.clear
        let strokeColor: Color = Color(hex: style.stroke) ?? Color.secondary
        let strokeWidth: CGFloat = style.border == .none ? 0 : 1
        let textWidth: CGFloat = max(CGFloat(note.w) - Self.padding * 2, 1)

        return Text(attributedText)
            .font(font)
            .foregroundStyle(textColor)
            .multilineTextAlignment(.leading)
            .frame(width: textWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(Self.padding)
            .background(shape.fill(fillColor))
            .overlay(shape.stroke(strokeColor, lineWidth: strokeWidth))
    }

    /// `**굵게**`, `*기울임*`, `~~취소선~~` 을 마크다운 인라인 문법으로 해석.
    private var attributedText: AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: note.text, options: options)) ?? AttributedString(note.text)
    }

    private var shape: AnyShape {
        switch style.border {
        case .none, .square: AnyShape(Rectangle())
        case .rounded: AnyShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        case .cloud: AnyShape(Capsule(style: .continuous)) // 구름 모양은 이후 직접 그린 Shape로 교체
        }
    }
}
