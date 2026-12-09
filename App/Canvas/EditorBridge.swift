import Foundation

/// 메뉴 명령(⌘B 등) → 지금 편집 중인 노트 입력 칸 연결.
/// NoteTextEditor 가 화면에 붙을 때 자기 동작을 등록한다.
@MainActor
final class EditorBridge {
    static let shared = EditorBridge()

    /// 선택한 글자를 `marker` 로 감싼다 (선택이 없으면 커서 자리에 marker 두 개를 넣고 그 사이로 커서 이동)
    var wrapSelection: ((String) -> Void)?

    func bold() { wrapSelection?("**") }
    func italic() { wrapSelection?("*") }
    func strikethrough() { wrapSelection?("~~") }
}
