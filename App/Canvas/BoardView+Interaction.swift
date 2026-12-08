import ScatterCore
import SwiftUI

// 보드 화면의 제스처와 편집 동작.
extension BoardView {
    // MARK: - 좌표

    func noteHeight(_ id: String) -> Double {
        Double(noteSizes[id]?.height ?? 32)
    }

    /// 드래그 중인 노트의 이동량 (캔버스 단위)
    func dragDelta(_ cam: Camera) -> CGSize {
        guard let drag = noteDrag else { return .zero }
        return CGSize(width: drag.translation.width / cam.zoom, height: drag.translation.height / cam.zoom)
    }

    /// 노트 ID → 화면 사각형. 드래그 중인 노트는 끌고 있는 위치에 둔다.
    func screenRects(_ cam: Camera) -> [String: CGRect] {
        let delta = dragDelta(cam)
        let moving = noteDrag?.ids ?? []
        var result: [String: CGRect] = [:]
        result.reserveCapacity(board.notes.count)
        for note in board.notes where result[note.id] == nil {
            var r = Rect(x: note.x, y: note.y, w: note.w, h: noteHeight(note.id))
            if moving.contains(note.id) {
                r.x += delta.width
                r.y += delta.height
            }
            result[note.id] = cam.toScreen(r, viewSize: viewSize)
        }
        return result
    }

    /// 노트 하나를 끌고 있을 때, 놓으면 연결될 노트.
    func currentDropTarget(_ cam: Camera) -> String? {
        guard let drag = noteDrag, drag.ids.count == 1 else { return nil }
        return board.noteID(at: cam.toCanvas(drag.location, viewSize: viewSize), excluding: drag.ids, height: noteHeight)
    }

    // MARK: - 실행 취소

    func connectUndo() {
        undoBox.undoManager = undoManager
        let binding = $document
        undoBox.setBoard = { binding.wrappedValue.board = $0 }
    }

    /// 편집 동작 하나를 마무리: 수정 시각 갱신 + 실행 취소 등록.
    func commit(_ actionName: String, before: Board) {
        guard before != document.board else { return }
        document.board.touch()
        undoBox.register(actionName, restore: before, redo: document.board)
    }

    // MARK: - 노트 만들기 · 편집

    func createNote(atScreen point: CGPoint) {
        endEditing()
        let before = document.board
        let p = liveCamera.toCanvas(point, viewSize: viewSize)
        // 커서가 노트 글자 시작 근처에 오도록 살짝 왼쪽 위에 만든다
        let id = document.board.addNote(at: Point(p.x - 10, p.y - 14))
        beginEditing(id, before: before)
    }

    func beginEditing(_ id: String, before: Board? = nil) {
        if editingID != nil, editingID != id { endEditing() }
        editStart = before ?? document.board
        editText = board.note(id: id)?.text ?? ""
        editingID = id
        selection = [id]
        // 편집용 TextField 가 화면에 생긴 다음 포커스를 준다
        Task { @MainActor in focusedNote = id }
    }

    func endEditing() {
        guard let id = editingID else { return }
        editingID = nil
        focusedNote = nil
        // 빈 노트는 남기지 않는다 (새로 만들고 아무것도 안 쓴 경우 실행 취소 기록도 남지 않음)
        if let note = board.note(id: id), note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            document.board.deleteNotes([id])
            selection.remove(id)
        }
        commit("노트 편집", before: editStart ?? document.board)
        editStart = nil
    }

    // MARK: - 선택 · 삭제

    func tapNote(_ id: String) {
        if editingID != nil, editingID != id { endEditing() }
        if Modifiers.shift || Modifiers.command {
            if selection.contains(id) { selection.remove(id) } else { selection.insert(id) }
        } else {
            selection = [id]
        }
    }

    func tapBackground() {
        endEditing()
        selection = []
    }

    /// 빈 곳 탭: 0.4초 안에 가까운 곳(24pt)을 한 번 더 누르면 두 번 탭 → 새 노트.
    func handleBackgroundTap(at location: CGPoint, now: Date = Date()) {
        if let last = lastBackgroundTap,
           now.timeIntervalSince(last.time) < 0.4,
           hypot(location.x - last.location.x, location.y - last.location.y) < 24
        {
            lastBackgroundTap = nil
            createNote(atScreen: location)
        } else {
            lastBackgroundTap = BackgroundTap(time: now, location: location)
            tapBackground()
        }
    }

    func deleteSelection() {
        guard !selection.isEmpty, editingID == nil else { return }
        let before = document.board
        document.board.deleteNotes(selection)
        selection = []
        commit("삭제", before: before)
    }

    // MARK: - 노트 드래그 (이동 / 연결)

    func noteDragGesture(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
            .onChanged { value in
                if noteDrag == nil {
                    endEditing()
                    if !selection.contains(id) {
                        selection = Modifiers.shift ? selection.union([id]) : [id]
                    }
                    noteDrag = NoteDrag(ids: selection, translation: .zero, location: value.location)
                }
                noteDrag?.translation = value.translation
                noteDrag?.location = value.location
            }
            .onEnded { value in finishNoteDrag(value) }
    }

    private func finishNoteDrag(_ value: DragGesture.Value) {
        guard let drag = noteDrag else { return }
        let cam = liveCamera
        let before = document.board
        noteDrag = nil

        // 노트 하나를 다른 노트 위에 놓으면: 이동하지 않고 연결을 토글 (Scapple 방식)
        if drag.ids.count == 1, let source = drag.ids.first,
           let target = board.noteID(
               at: cam.toCanvas(value.location, viewSize: viewSize), excluding: drag.ids, height: noteHeight)
        {
            let arrow = Modifiers.option
            document.board.toggleLink(
                between: source, and: target,
                kind: arrow ? .solid : .dotted,
                arrow: arrow ? .forward : .none
            )
            commit("연결", before: before)
            return
        }

        let delta = Point(Double(value.translation.width / cam.zoom), Double(value.translation.height / cam.zoom))
        document.board.moveNotes(drag.ids, by: delta)
        commit("이동", before: before)
    }

    // MARK: - 화면 이동 · 확대

    var panGesture: some Gesture {
        DragGesture(minimumDistance: 1)
            .updating($panTranslation) { value, state, _ in state = value.translation }
            .onEnded { value in
                camera.pan.width += value.translation.width
                camera.pan.height += value.translation.height
            }
    }

    var zoomGesture: some Gesture {
        MagnifyGesture()
            .updating($pinchScale) { value, state, _ in state = value.magnification }
            .onEnded { value in camera.zoom = Camera.clamp(camera.zoom * value.magnification) }
    }

    /// macOS 트랙패드 스크롤: 화면 이동, ⌘+스크롤: 커서 위치 기준 확대/축소
    func handleScroll(dx: CGFloat, dy: CGFloat, zoom: Bool, at point: CGPoint) {
        if zoom {
            let factor = exp(dy * 0.01)
            camera = camera.zoomed(to: camera.zoom * factor, around: point, viewSize: viewSize)
        } else {
            camera.pan.width += dx
            camera.pan.height += dy
        }
    }

    func fitToContent() {
        guard let bounds = board.contentBounds(height: noteHeight) else { return }
        withAnimation(.snappy) { camera = .fitting(bounds, in: viewSize) }
    }

    // MARK: - 내보내기

    func exportPNG() {
        endEditing()
        guard let data = PNGExport.render(board: board, height: noteHeight) else { return }
        pngFile = PNGFile(data: data)
        isExportingPNG = true
    }
}
