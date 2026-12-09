import Foundation
import ScatterCore

/// 메뉴 명령(⌘B 등) → 지금 편집 중인 노트 입력 칸 연결.
/// NoteTextEditor 가 화면에 붙을 때 자기 동작을 등록한다.
@MainActor
final class EditorBridge {
    static let shared = EditorBridge()

    /// 선택한 글자를 앞·뒤 표시로 감싼다 (선택이 없으면 커서 자리에 두 표시를 넣고 그 사이로 커서 이동)
    var wrapSelection: ((_ open: String, _ close: String) -> Void)?

    func bold() { wrapSelection?("**", "**") }
    func italic() { wrapSelection?("*", "*") }
    func strikethrough() { wrapSelection?("~~", "~~") }
    /// 고른 글자에 색 입히기 `{#RRGGBB}…{/}`
    func color(_ hex: String) { wrapSelection?(InlineColor.open(hex), InlineColor.close) }

    /// 글자 색 메뉴에 보이는 색
    static let textColors: [(hex: String, name: String)] = [
        ("#E53935", "빨강"), ("#FB8C00", "주황"), ("#FDD835", "노랑"), ("#43A047", "초록"),
        ("#1E88E5", "파랑"), ("#8E24AA", "보라"), ("#757575", "회색"),
    ]
}
