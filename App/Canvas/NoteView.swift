import ScatterCore
import SwiftUI

/// 노트의 겉모양(배경, 테두리, 선택 표시). 안쪽 내용은 보기용 Text 또는 편집용 TextField.
struct NoteChrome<Content: View>: View {
    static var padding: CGFloat { 6 }

    let style: NoteStyle
    let width: Double
    var isSelected = false
    var isDropTarget = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        let font = Font.system(size: CGFloat(style.fontSize))
        let textColor: Color = Color(hex: style.textColor) ?? Color.primary
        let fillColor: Color = Color(hex: style.fill) ?? Color.clear
        let strokeColor: Color = Color(hex: style.stroke) ?? Color.secondary
        let strokeWidth: CGFloat = style.border == .none ? 0 : 1
        let textWidth: CGFloat = max(CGFloat(width) - Self.padding * 2, 1)
        let shape = NoteShape(border: style.border)

        return content()
            .font(font)
            .foregroundStyle(textColor)
            .multilineTextAlignment(.leading)
            .frame(width: textWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(Self.padding)
            .background(shape.fill(fillColor))
            .overlay(shape.stroke(strokeColor, lineWidth: strokeWidth))
            .overlay {
                if isSelected || isDropTarget {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: isDropTarget ? [5, 3] : []))
                        .padding(-2)
                }
            }
            .contentShape(Rectangle())
    }
}

/// 보기 전용 노트 (보드 화면과 PNG 내보내기에서 사용).
struct NoteView: View {
    let note: Note
    let style: NoteStyle
    var isSelected = false
    var isDropTarget = false

    var body: some View {
        NoteChrome(style: style, width: note.w, isSelected: isSelected, isDropTarget: isDropTarget) {
            Text(NoteMarkup.attributed(note.text))
        }
    }
}

enum NoteMarkup {
    /// `**굵게**`, `*기울임*`, `~~취소선~~` 을 마크다운 인라인 문법으로 해석.
    static func attributed(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

/// 테두리 모양. 구름 모양은 이후 직접 그린 Shape로 교체 예정.
struct NoteShape: Shape {
    let border: NoteBorder

    func path(in rect: CGRect) -> Path {
        switch border {
        case .none, .square: Rectangle().path(in: rect)
        case .rounded: RoundedRectangle(cornerRadius: 8, style: .continuous).path(in: rect)
        case .cloud: Capsule(style: .continuous).path(in: rect)
        }
    }
}
