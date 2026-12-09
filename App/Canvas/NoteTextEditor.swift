import SwiftUI

/// 노트 편집용 글자 입력 칸.
///
/// SwiftUI TextField 대신 UITextView / NSTextView 를 쓰는 이유:
/// 1. **실행 취소 분리** — 입력 칸이 글자마다 남기는 실행 취소 기록을 자기만의 UndoManager 에 둔다.
///    (공용 UndoManager 에 섞이면 ⌘Z 가 "노트 만들기" 대신 "글자 하나 지우기"가 된다)
/// 2. **한글 조합 보호** — 조합 중(markedText)에는 바깥에서 글자를 덮어쓰지 않는다.
/// 3. Return = 편집 끝, ⌥/⇧+Return = 줄바꿈, Esc = 편집 끝
struct NoteTextEditor {
    @Binding var text: String
    var fontSize: CGFloat
    var textColorHex: String
    var fillHex: String = ""
    var fontName: String = ""
    var onCommit: () -> Void
    /// 편집을 끝내고 바로 아래에 새 노트 (Tab, 키보드 막대 "다음") — 아이디어를 연달아 쏟아낼 때
    var onNext: (() -> Void)?
}

#if os(iOS)
import UIKit

extension NoteTextEditor: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> EditorTextView {
        let view = EditorTextView()
        view.delegate = context.coordinator
        view.onEscape = { context.coordinator.parent.onCommit() }
        view.isScrollEnabled = false
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.font = NoteFonts.platform(fontName, size: fontSize)
        view.textColor = UIColor(Color.noteText(textColorHex, fill: fillHex))
        view.text = text
        view.accessibilityIdentifier = "note.editor"
        view.inputAccessoryView = Self.formatBar(
            commit: { context.coordinator.parent.onCommit() },
            next: { (context.coordinator.parent.onNext ?? context.coordinator.parent.onCommit)() }
        )
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let coordinator = context.coordinator
        EditorBridge.shared.wrapSelection = { [weak view] open, close in
            guard let view, let range = view.selectedTextRange else { return }
            let selected = view.text(in: range) ?? ""
            view.replace(range, withText: open + selected + close)
            if selected.isEmpty, let p = view.position(from: range.start, offset: open.count) {
                view.selectedTextRange = view.textRange(from: p, to: p)
            }
            coordinator.parent.text = view.text
        }
        Task { @MainActor in view.becomeFirstResponder() }
        return view
    }

    /// 키보드 위 막대: 굵게 · 기울임 · 취소선 · 완료 (하드웨어 키보드가 없을 때도 꾸밀 수 있게)
    @MainActor
    static func formatBar(commit: @escaping () -> Void, next: @escaping () -> Void) -> UIToolbar {
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        func item(_ symbol: String, _ label: String, _ id: String, _ action: @escaping @MainActor () -> Void) -> UIBarButtonItem {
            let b = UIBarButtonItem(image: UIImage(systemName: symbol), primaryAction: UIAction { _ in MainActor.assumeIsolated { action() } })
            b.accessibilityLabel = label
            b.accessibilityIdentifier = id
            return b
        }
        /// 글자 색: 누르면 색 목록, 고르면 선택한 글자(없으면 커서 자리)에 색 표시
        func colorItem() -> UIBarButtonItem {
            let actions = EditorBridge.textColors.map { c in
                let swatch = UIImage(systemName: "circle.fill")?
                    .withTintColor(UIColor(Color(hex: c.hex) ?? .red), renderingMode: .alwaysOriginal)
                let a = UIAction(title: String(localized: String.LocalizationValue(c.name)), image: swatch) { _ in
                    MainActor.assumeIsolated { EditorBridge.shared.color(c.hex) }
                }
                a.accessibilityIdentifier = "kb.color.\(c.hex)"
                return a
            }
            let b = UIBarButtonItem(image: UIImage(systemName: "paintbrush.pointed"), menu: UIMenu(title: String(localized: "글자 색"), children: actions))
            b.accessibilityLabel = String(localized: "글자 색")
            b.accessibilityIdentifier = "kb.color"
            return b
        }
        let nextItem = UIBarButtonItem(title: String(localized: "다음 노트"), image: UIImage(systemName: "text.append"),
                                       primaryAction: UIAction { _ in next() })
        nextItem.accessibilityIdentifier = "kb.next"
        let done = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { _ in commit() })
        done.accessibilityIdentifier = "kb.done"
        bar.items = [
            item("bold", String(localized: "굵게"), "kb.bold") { EditorBridge.shared.bold() },
            item("italic", String(localized: "기울임"), "kb.italic") { EditorBridge.shared.italic() },
            item("strikethrough", String(localized: "취소선"), "kb.strike") { EditorBridge.shared.strikethrough() },
            colorItem(),
            .flexibleSpace(),
            nextItem,
            done,
        ]
        bar.sizeToFit()
        return bar
    }

    func updateUIView(_ view: EditorTextView, context: Context) {
        context.coordinator.parent = self
        // 한글 조합 중에는 덮어쓰지 않는다
        if view.markedTextRange == nil, view.text != text { view.text = text }
        view.font = NoteFonts.platform(fontName, size: fontSize)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView view: EditorTextView, context: Context) -> CGSize? {
        let width = proposal.width ?? 100
        let fit = view.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: max(fit.height, fontSize * 1.3))
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: NoteTextEditor

        init(_ parent: NoteTextEditor) { self.parent = parent }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            // Tab = 다음 노트 (하드웨어 키보드)
            if text == "\t", let next = parent.onNext {
                next()
                return false
            }
            // 조합 중이 아닌 Return 은 편집 끝 (하드웨어 키보드 ⇧Return 은 줄바꿈)
            if text == "\n", textView.markedTextRange == nil,
               (textView as? EditorTextView)?.shiftHeld != true
            {
                parent.onCommit()
                return false
            }
            return true
        }
    }
}

/// 자기만의 실행 취소 기록을 가진 UITextView
final class EditorTextView: UITextView {
    private let privateUndoManager = UndoManager()
    var onEscape: (() -> Void)?
    fileprivate var shiftHeld = false

    override var undoManager: UndoManager? { privateUndoManager }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        shiftHeld = presses.contains { $0.key?.modifierFlags.contains(.shift) == true }
        if presses.contains(where: { $0.key?.keyCode == .keyboardEscape }) {
            onEscape?()
            return
        }
        super.pressesBegan(presses, with: event)
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        shiftHeld = false
        super.pressesEnded(presses, with: event)
    }
}

#elseif os(macOS)
import AppKit

extension NoteTextEditor: NSViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSTextView {
        let view = NSTextView()
        view.delegate = context.coordinator
        view.drawsBackground = false
        view.isRichText = false
        view.allowsUndo = true
        view.textContainerInset = .zero
        view.textContainer?.lineFragmentPadding = 0
        view.textContainer?.widthTracksTextView = true
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.font = NoteFonts.platform(fontName, size: fontSize)
        view.textColor = NSColor(Color.noteText(textColorHex, fill: fillHex))
        view.string = text
        view.setAccessibilityIdentifier("note.editor")
        EditorBridge.shared.wrapSelection = { [weak view] open, close in
            guard let view else { return }
            let range = view.selectedRange()
            let selected = (view.string as NSString).substring(with: range)
            view.insertText(open + selected + close, replacementRange: range) // textDidChange 호출됨
            if selected.isEmpty {
                view.setSelectedRange(NSRange(location: range.location + (open as NSString).length, length: 0))
            }
        }
        Task { @MainActor in view.window?.makeFirstResponder(view) }
        return view
    }

    func updateNSView(_ view: NSTextView, context: Context) {
        context.coordinator.parent = self
        // 한글 조합 중에는 덮어쓰지 않는다
        if !view.hasMarkedText(), view.string != text { view.string = text }
        view.font = NoteFonts.platform(fontName, size: fontSize)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView view: NSTextView, context: Context) -> CGSize? {
        let width = proposal.width ?? 100
        guard let container = view.textContainer, let layout = view.layoutManager else { return nil }
        container.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
        layout.ensureLayout(for: container)
        let used = layout.usedRect(for: container)
        return CGSize(width: width, height: max(ceil(used.height), fontSize * 1.3))
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: NoteTextEditor
        private let privateUndoManager = UndoManager()

        init(_ parent: NoteTextEditor) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let view = notification.object as? NSTextView else { return }
            parent.text = view.string
        }

        /// 입력 칸 전용 실행 취소 기록
        func undoManager(for view: NSTextView) -> UndoManager? { privateUndoManager }

        func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                // ⌥/⇧ + Return 은 줄바꿈, 그냥 Return 은 편집 끝
                let flags = NSApp.currentEvent?.modifierFlags ?? []
                if flags.contains(.option) || flags.contains(.shift) {
                    textView.insertNewlineIgnoringFieldEditor(nil)
                } else {
                    parent.onCommit()
                }
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                parent.onCommit()
                return true
            case #selector(NSResponder.insertTab(_:)):
                // Tab = 편집 끝 + 바로 아래 새 노트
                (parent.onNext ?? parent.onCommit)()
                return true
            default:
                return false
            }
        }
    }
}
#endif
