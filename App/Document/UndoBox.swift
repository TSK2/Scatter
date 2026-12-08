import ScatterCore
import SwiftUI

/// 보드 스냅샷 기반 실행 취소.
///
/// 편집 동작 하나가 끝날 때 "이전 보드"를 UndoManager 에 등록한다.
/// Board 는 값 타입(배열은 copy-on-write)이라 스냅샷 비용이 작다.
@MainActor
final class UndoBox {
    weak var undoManager: UndoManager?
    /// 보드를 바꾸는 함수. 뷰가 나타날 때 문서 바인딩으로 연결한다.
    var setBoard: ((Board) -> Void)?

    func register(_ actionName: String, restore before: Board, redo after: Board) {
        guard let undoManager, before != after else { return }
        undoManager.registerUndo(withTarget: self) { box in
            MainActor.assumeIsolated {
                box.setBoard?(before)
                // 다시 실행(redo)을 위해 반대 방향으로 등록
                box.register(actionName, restore: after, redo: before)
            }
        }
        undoManager.setActionName(actionName)
    }
}
