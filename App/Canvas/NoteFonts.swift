import ScatterCore
import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// 노트 글꼴 이름(`NoteFont`) → 화면 글꼴.
@MainActor
enum NoteFonts {
    /// 글꼴 메뉴에 바로 보이는 추천 글꼴 (애플 기기에 기본으로 있는 것)
    static let suggestions: [(name: String, title: LocalizedStringKey)] = [
        ("Noteworthy", "손글씨"),
        ("Chalkboard SE", "칠판"),
        ("Snell Roundhand", "필기체"),
        ("Avenir Next", "에이버니어"),
    ]

    static func title(_ name: String) -> LocalizedStringKey {
        switch name {
        case NoteFont.system: "기본"
        case NoteFont.serif: "명조"
        case NoteFont.rounded: "둥근"
        case NoteFont.mono: "고정폭"
        default: suggestions.first { $0.name == name }?.title ?? LocalizedStringKey(name)
        }
    }

    static func font(_ name: String, size: CGFloat) -> Font {
        switch name {
        case NoteFont.system: .system(size: size)
        case NoteFont.serif: .system(size: size, design: .serif)
        case NoteFont.rounded: .system(size: size, design: .rounded)
        case NoteFont.mono: .system(size: size, design: .monospaced)
        default: .custom(name, size: size)
        }
    }

    #if os(iOS)
    static func platform(_ name: String, size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size)
        let design: UIFontDescriptor.SystemDesign? = switch name {
        case NoteFont.serif: .serif
        case NoteFont.rounded: .rounded
        case NoteFont.mono: .monospaced
        default: nil
        }
        if let design, let d = base.fontDescriptor.withDesign(design) { return UIFont(descriptor: d, size: size) }
        if name.isEmpty || NoteFont.designs.contains(name) { return base }
        return UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: name]), size: size)
    }

    static var families: [String] { UIFont.familyNames.sorted() }
    #else
    static func platform(_ name: String, size: CGFloat) -> NSFont {
        let base = NSFont.systemFont(ofSize: size)
        let design: NSFontDescriptor.SystemDesign? = switch name {
        case NoteFont.serif: .serif
        case NoteFont.rounded: .rounded
        case NoteFont.mono: .monospaced
        default: nil
        }
        if let design, let d = base.fontDescriptor.withDesign(design) { return NSFont(descriptor: d, size: size) ?? base }
        if name.isEmpty || NoteFont.designs.contains(name) { return base }
        return NSFont(descriptor: NSFontDescriptor(fontAttributes: [.family: name]), size: size) ?? base
    }

    static var families: [String] { NSFontManager.shared.availableFontFamilies.sorted() }
    #endif
}

/// 기기에 있는 모든 글꼴에서 고르기 (검색 가능, 각 줄은 그 글꼴로 보여 줌)
struct FontListSheet: View {
    let current: String
    var onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List(NoteFonts.families.filter { query.isEmpty || $0.localizedCaseInsensitiveContains(query) }, id: \.self) { family in
                Button {
                    onPick(family)
                    dismiss()
                } label: {
                    HStack {
                        Text(family).font(.custom(family, size: 17))
                        Spacer()
                        if family == current { Image(systemName: "checkmark").foregroundStyle(.tint) }
                    }
                }
                .foregroundStyle(.primary)
            }
            .searchable(text: $query, prompt: Text("글꼴 이름"))
            .navigationTitle("글꼴 고르기")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } }
            }
        }
        .frame(minWidth: 360, minHeight: 480)
    }
}

/// 보드 배경 무늬 (점·격자·줄). 화면 이동·확대를 따라 움직인다.
struct BoardPatternLayer: View {
    let pattern: Board.Settings.Pattern
    let camera: Camera

    var body: some View {
        Canvas { ctx, size in
            let step = 24 * camera.zoom
            guard step >= 8 else { return }
            // 보드 (0,0) 의 화면 위치에 맞춰 무늬를 맞춘다
            let ox = (size.width / 2 + camera.pan.width).truncatingRemainder(dividingBy: step)
            let oy = (size.height / 2 + camera.pan.height).truncatingRemainder(dividingBy: step)
            let shade = GraphicsContext.Shading.color(Color.primary.opacity(0.16))
            switch pattern {
            case .none:
                break
            case .dots:
                var p = Path()
                var y = oy
                while y < size.height {
                    var x = ox
                    while x < size.width {
                        p.addEllipse(in: CGRect(x: x - 1.2, y: y - 1.2, width: 2.4, height: 2.4))
                        x += step
                    }
                    y += step
                }
                ctx.fill(p, with: shade)
            case .grid, .lines:
                var p = Path()
                var y = oy
                while y < size.height {
                    p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                if pattern == .grid {
                    var x = ox
                    while x < size.width {
                        p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height))
                        x += step
                    }
                }
                ctx.stroke(p, with: shade, lineWidth: 0.6)
            }
        }
        .allowsHitTesting(false)
    }
}
