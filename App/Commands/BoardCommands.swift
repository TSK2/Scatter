import ScatterCore
import SwiftUI

/// 현재 앞에 있는 보드 창이 메뉴 막대에 넘겨주는 동작들.
struct BoardActions {
    var hasSelection: Bool
    var selectionCount: Int
    var isEditing: Bool
    var hasNotes: Bool

    var cut: () -> Void
    var copy: () -> Void
    var paste: () -> Void
    var duplicate: () -> Void
    var selectAll: () -> Void
    var delete: () -> Void
    var setLinkKind: (LinkKind) -> Void
    var setArrow: (LinkArrow) -> Void
    var setCurved: (Bool) -> Void
    var nudge: (Double, Double) -> Void
    var align: (AlignEdge) -> Void
    var distribute: (LayoutAxis) -> Void
    var stack: () -> Void
    var makeRegion: () -> Void
    var gridOn: Bool
    var toggleGrid: () -> Void
    var exportPNG: () -> Void
    var exportSVG: () -> Void
    var exportPDF: () -> Void
    var exportMarkdown: () -> Void
    var exportOPML: () -> Void
}

private struct BoardActionsKey: FocusedValueKey {
    typealias Value = BoardActions
}

extension FocusedValues {
    var boardActions: BoardActions? {
        get { self[BoardActionsKey.self] }
        set { self[BoardActionsKey.self] = newValue }
    }
}

/// 메뉴 막대 (macOS) / ⌘ 길게 누르기 단축키 목록 (iPadOS)
struct BoardCommands: Commands {
    @FocusedValue(\.boardActions) private var actions

    /// 보드 동작을 할 수 없거나 글자 편집 중이면 시스템 편집 동작으로 넘긴다.
    private var boardHandlesEdit: Bool {
        guard let actions else { return false }
        return !actions.isEditing
    }

    var body: some Commands {
        CommandGroup(replacing: .pasteboard) {
            Button("오려두기") {
                if boardHandlesEdit { actions?.cut() } else { StandardEdit.send(.cut) }
            }
            .keyboardShortcut("x")

            Button("복사하기") {
                if boardHandlesEdit { actions?.copy() } else { StandardEdit.send(.copy) }
            }
            .keyboardShortcut("c")

            Button("붙여넣기") {
                if boardHandlesEdit { actions?.paste() } else { StandardEdit.send(.paste) }
            }
            .keyboardShortcut("v")

            Button("복제") { actions?.duplicate() }
                .keyboardShortcut("d")
                .disabled(!boardHandlesEdit || actions?.hasSelection != true)

            Divider()

            Button("모두 선택") {
                if boardHandlesEdit { actions?.selectAll() } else { StandardEdit.send(.selectAll) }
            }
            .keyboardShortcut("a")

            Button("선택 항목 삭제") { actions?.delete() }
                .disabled(!boardHandlesEdit || actions?.hasSelection != true)
        }

        CommandMenu("연결") {
            let enabled = boardHandlesEdit && (actions?.selectionCount ?? 0) >= 2
            Button("점선") { actions?.setLinkKind(.dotted) }.disabled(!enabled)
            Button("파선") { actions?.setLinkKind(.dashed) }.disabled(!enabled)
            Button("실선") { actions?.setLinkKind(.solid) }.disabled(!enabled)
            Divider()
            Button("곡선으로") { actions?.setCurved(true) }.disabled(!enabled)
            Button("직선으로") { actions?.setCurved(false) }.disabled(!enabled)
            Divider()
            Button("화살표 없음") { actions?.setArrow(.none) }.disabled(!enabled)
            Button("화살표 →") { actions?.setArrow(.forward) }.disabled(!enabled)
            Button("화살표 ←") { actions?.setArrow(.backward) }.disabled(!enabled)
            Button("양방향 화살표 ↔") { actions?.setArrow(.both) }.disabled(!enabled)
        }

        // 화살표 키로 선택한 노트 옮기기. 글자 편집 중에는 꺼져서 화살표가 커서 이동으로 간다.
        CommandMenu("배치") {
            let enabled = boardHandlesEdit && actions?.hasSelection == true
            Group {
                Button("위로 1pt") { actions?.nudge(0, -1) }.keyboardShortcut(.upArrow, modifiers: [])
                Button("아래로 1pt") { actions?.nudge(0, 1) }.keyboardShortcut(.downArrow, modifiers: [])
                Button("왼쪽으로 1pt") { actions?.nudge(-1, 0) }.keyboardShortcut(.leftArrow, modifiers: [])
                Button("오른쪽으로 1pt") { actions?.nudge(1, 0) }.keyboardShortcut(.rightArrow, modifiers: [])
                Divider()
                Button("위로 10pt") { actions?.nudge(0, -10) }.keyboardShortcut(.upArrow, modifiers: .shift)
                Button("아래로 10pt") { actions?.nudge(0, 10) }.keyboardShortcut(.downArrow, modifiers: .shift)
                Button("왼쪽으로 10pt") { actions?.nudge(-10, 0) }.keyboardShortcut(.leftArrow, modifiers: .shift)
                Button("오른쪽으로 10pt") { actions?.nudge(10, 0) }.keyboardShortcut(.rightArrow, modifiers: .shift)
            }
            .disabled(!enabled)

            Divider()
            let count = boardHandlesEdit ? (actions?.selectionCount ?? 0) : 0
            Menu("정렬") {
                Button("왼쪽") { actions?.align(.left) }
                Button("가로 가운데") { actions?.align(.centerX) }
                Button("오른쪽") { actions?.align(.right) }
                Divider()
                Button("위") { actions?.align(.top) }
                Button("세로 가운데") { actions?.align(.centerY) }
                Button("아래") { actions?.align(.bottom) }
            }
            .disabled(count < 2)
            Button("가로로 균등 분배") { actions?.distribute(.horizontal) }.disabled(count < 3)
            Button("세로로 균등 분배") { actions?.distribute(.vertical) }.disabled(count < 3)
            Button("세로로 붙여 쌓기") { actions?.stack() }
                .keyboardShortcut("k", modifiers: [.command, .option])
                .disabled(count < 2)
            Divider()
            Button("영역으로 묶기") { actions?.makeRegion() }
                .keyboardShortcut("b", modifiers: [.command, .option])
                .disabled(count < 1)
            if actions?.gridOn == true {
                Button("격자에 맞추기 끄기") { actions?.toggleGrid() }
            } else {
                Button("격자에 맞추기 켜기") { actions?.toggleGrid() }.disabled(actions == nil)
            }
        }

        // 노트 글자 편집 중에만: 선택한 글자를 서식 기호로 감싼다
        CommandMenu("서식") {
            let editing = actions?.isEditing == true
            Button("굵게") { EditorBridge.shared.bold() }
                .keyboardShortcut("b")
                .disabled(!editing)
            Button("기울임") { EditorBridge.shared.italic() }
                .keyboardShortcut("i")
                .disabled(!editing)
            Button("취소선") { EditorBridge.shared.strikethrough() }
                .keyboardShortcut("x", modifiers: [.command, .shift])
            Menu("글자 색") {
                ForEach(EditorBridge.textColors, id: \.hex) { c in
                    Button(LocalizedStringKey(c.name)) { EditorBridge.shared.color(c.hex) }
                }
            }
                .disabled(!editing)
        }

        CommandGroup(after: .importExport) {
            Button("PNG로 내보내기…") { actions?.exportPNG() }
                .disabled(actions?.hasNotes != true)
            Button("SVG로 내보내기…") { actions?.exportSVG() }
                .disabled(actions?.hasNotes != true)
            Button("PDF로 내보내기…") { actions?.exportPDF() }
                .disabled(actions?.hasNotes != true)
            Button("목차로 내보내기 (Markdown)…") { actions?.exportMarkdown() }
                .disabled(actions?.hasNotes != true)
            Button("목차로 내보내기 (OPML)…") { actions?.exportOPML() }
                .disabled(actions?.hasNotes != true)
        }
    }
}
