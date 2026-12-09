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
        let t = noteDrag?.translation ?? regionDrag?.translation ?? .zero
        return CGSize(width: t.width / cam.zoom, height: t.height / cam.zoom)
    }

    /// 노트 ID → 화면 사각형. 드래그 중인 노트는 끌고 있는 위치에 둔다.
    func screenRects(_ cam: Camera) -> [String: CGRect] {
        let delta = dragDelta(cam)
        // 노트를 끄는 중이면 그 노트들, 배경 영역을 끄는 중이면 영역 안의 노트들이 함께 움직인다
        let moving = noteDrag?.ids ?? regionDrag?.carrying ?? []
        var result: [String: CGRect] = [:]
        let notes = displayNotes
        result.reserveCapacity(notes.count)
        for note in notes where result[note.id] == nil {
            var r = Rect(x: note.x, y: note.y, w: note.w, h: noteHeight(note.id))
            if moving.contains(note.id) {
                r.x += delta.width
                r.y += delta.height
            }
            result[note.id] = cam.toScreen(r, viewSize: viewSize)
        }
        return result
    }

    /// 노트 하나(또는 연결 핸들)를 끌고 있을 때, 놓으면 연결될 노트.
    func currentDropTarget(_ cam: Camera) -> String? {
        if let link = linkDrag {
            return board.noteID(at: cam.toCanvas(link.location, viewSize: viewSize), excluding: [link.from],
                                height: noteHeight)
        }
        guard let drag = noteDrag, drag.ids.count == 1 else { return nil }
        return board.noteID(at: cam.toCanvas(drag.location, viewSize: viewSize), excluding: drag.ids, height: noteHeight)
    }

    // MARK: - 문서 변경 (= 실행 취소 단위)

    /// 사용자 동작 하나를 문서에 **한 번에** 반영한다.
    ///
    /// SwiftUI 의 FileDocument 는 문서 바인딩이 바뀔 때마다 실행 취소 기록을 스스로 남긴다.
    /// (실기기 진단: 직접 등록한 기록과 섞이면 실행 취소가 엉뚱하게 동작했다)
    /// 그래서 직접 등록하지 않고, 동작마다 복사본을 고쳐 한 번만 대입해 "동작 1개 = 실행 취소 1번"을 만든다.
    func apply(_ actionName: String, _ change: (inout Board) -> Void) {
        var next = document.board
        change(&next)
        guard next != document.board else { return }
        next.touch()
        document.board = next
        undoManager?.setActionName(String(localized: String.LocalizationValue(actionName)))
    }

    // MARK: - 노트 만들기 · 편집

    /// 새 노트는 편집이 끝나고 글자가 있을 때 문서에 들어간다 (빈 노트는 흔적이 남지 않음).
    /// 빠른 연속 입력: 지금 노트를 끝내고 바로 아래에 같은 모양·너비의 새 노트를 연다.
    /// 지금 노트가 비어 있으면 그냥 편집만 끝낸다.
    func commitAndNext() {
        guard let id = editingID, let current = displayNotes.first(where: { $0.id == id }) else { return }
        let height = noteHeight(id)
        endEditing()
        guard board.note(id: id) != nil else { return }
        var y = current.y + height + 12
        if board.settings.gridSnap { y = Board.snap(y) }
        let note = Note(x: current.x, y: y.rounded(), w: current.w, style: current.style, overrides: current.overrides)
        pendingNote = note
        editText = ""
        editingID = note.id
        selection = [note.id]
        // 키보드에 가리지 않게: 새 노트가 화면 아래쪽 절반에 오면 위로 올린다
        let screenY = liveCamera.toScreen(Point(note.x, note.y), viewSize: viewSize).y
        let limit = viewSize.height * 0.45
        if screenY > limit {
            withAnimation(.snappy) { camera.pan.height -= screenY - limit }
        }
    }

    func createNote(atScreen point: CGPoint, linkedFrom source: String? = nil) {
        endEditing()
        pendingLinkFrom = source
        let p = liveCamera.toCanvas(point, viewSize: viewSize)
        // 커서가 노트 글자 시작 근처에 오도록 살짝 왼쪽 위에 만든다
        var x = (p.x - 10).rounded(), y = (p.y - 14).rounded()
        if board.settings.gridSnap { x = Board.snap(x); y = Board.snap(y) }
        let note = Note(x: x, y: y)
        selectedRegion = nil
        pendingNote = note
        editText = ""
        editingID = note.id
        selection = [note.id]
    }

    func beginEditing(_ id: String) {
        if editingID == id { return }
        endEditing()
        guard let note = board.note(id: id) else { return }
        editText = note.text
        editingID = id
        selection = [id]
        // 포커스는 NoteTextEditor 가 화면에 붙을 때 스스로 가져간다
    }

    /// 입력 칸 하나가 쓰는 바인딩. 지금 편집 중인 노트의 입력 칸만 글자를 바꿀 수 있다.
    /// (앞 노트 입력 칸이 늦게 보내는 값 — 한글 조합 확정 등 — 은 무시해서 글자가 섞이지 않게 한다)
    func editorBinding(for id: String) -> Binding<String> {
        Binding(
            get: { editingID == id ? editText : "" },
            set: { if editingID == id { editText = $0 } }
        )
    }

    func endEditing() {
        guard let id = editingID else { return }
        let text = editText
        let isEmpty = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        editingID = nil
        editText = ""

        if let new = pendingNote, new.id == id {
            let source = pendingLinkFrom
            pendingNote = nil
            pendingLinkFrom = nil
            if isEmpty {
                selection.remove(id)
            } else {
                // 선 긋기로 만든 노트면 연결까지 한 번에 (실행 취소 1번)
                apply("노트 만들기") { board in
                    board.notes.append(Note(id: new.id, x: new.x, y: new.y, w: new.w, text: text))
                    if let source, board.note(id: source) != nil { board.toggleLink(between: source, and: new.id) }
                }
            }
        } else if isEmpty, board.note(id: id)?.image == nil {
            apply("노트 삭제") { $0.deleteNotes([id]) }
            selection.remove(id)
        } else if board.note(id: id)?.text != text {
            apply("노트 편집") { $0.setText(text, of: id) }
        }
    }

    // MARK: - 선택 · 삭제

    func tapNote(_ id: String) {
        if editingID != nil, editingID != id { endEditing() }
        selectedRegion = nil
        selectedLink = nil
        // 선택 모드(iPad)에서는 탭할 때마다 선택에 넣고 빼기
        if Modifiers.shift || Modifiers.command || selectMode {
            if selection.contains(id) { selection.remove(id) } else { selection.insert(id) }
        } else {
            selection = [id]
        }
    }

    func tapBackground(at location: CGPoint) {
        endEditing()
        selection = []
        selectRegion(at: location)
    }

    /// 빈 곳 탭: 0.4초 안에 가까운 곳(24pt)을 한 번 더 누르면 두 번 탭 → 새 노트.
    func handleBackgroundTap(at location: CGPoint, now: Date = Date()) {
        // 길게 눌러 노트를 만든 직후 손을 뗄 때 들어오는 탭은 무시 (방금 만든 노트가 닫히지 않게)
        if let pressed = lastLongPress, now.timeIntervalSince(pressed) < 1.5 {
            lastLongPress = nil
            return
        }
        // 연결선 근처를 누르면 그 선을 고른다 (두 번 탭 새 노트보다 먼저)
        if editingID == nil, let id = linkHit(at: location) {
            lastBackgroundTap = nil
            selection = []
            selectedRegion = nil
            selectedLink = id
            return
        }
        selectedLink = nil
        if let last = lastBackgroundTap,
           now.timeIntervalSince(last.time) < 0.4,
           hypot(location.x - last.location.x, location.y - last.location.y) < 24
        {
            lastBackgroundTap = nil
            createNote(atScreen: location)
        } else {
            lastBackgroundTap = BackgroundTap(time: now, location: location)
            tapBackground(at: location)
        }
    }

    func selectAll() {
        endEditing()
        selection = Set(board.notes.map(\.id))
    }

    func deleteSelection() {
        guard editingID == nil else { return }
        if let id = selectedLink {
            deleteSelectedLink(id)
            return
        }
        if selection.isEmpty, selectedRegion != nil {
            deleteSelectedRegion()
            return
        }
        guard !selection.isEmpty else { return }
        let ids = selection
        apply("삭제") { $0.deleteNotes(ids) }
        selection = []
    }

    // MARK: - 복사 · 붙여넣기 · 복제

    func copySelection() {
        guard let clip = board.clip(of: selection) else { return }
        Clipboard.write(clip)
        pasteCount = 0
    }

    func cutSelection() {
        guard !selection.isEmpty else { return }
        copySelection()
        let ids = selection
        apply("오려두기") { $0.deleteNotes(ids) }
        selection = []
        pasteCount = -1 // 오려둔 자리에 그대로 붙여넣기
    }

    func paste() {
        endEditing()
        let content = Clipboard.read()
        var newIDs: [String] = []
        if let clip = content.clip {
            pasteCount += 1
            let step = Double(24 * pasteCount)
            apply("붙여넣기") { newIDs = $0.paste(clip, offset: Point(step, step)) }
        } else if let image = content.image {
            insertImage(image, atScreen: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2))
            return
        } else if let text = content.text {
            let center = liveCamera.toCanvas(CGPoint(x: viewSize.width / 2, y: viewSize.height / 2), viewSize: viewSize)
            apply("붙여넣기") { if let id = $0.pasteText(text, at: center) { newIDs = [id] } }
        }
        if !newIDs.isEmpty { selection = Set(newIDs) }
    }

    func duplicateSelection() {
        guard editingID == nil, let clip = board.clip(of: selection) else { return }
        var newIDs: [String] = []
        apply("복제") { newIDs = $0.paste(clip, offset: Point(24, 24)) }
        selection = Set(newIDs)
    }

    /// 화살표 키로 선택한 노트를 조금씩 옮긴다.
    func nudgeSelection(dx: Double, dy: Double) {
        guard !selection.isEmpty, editingID == nil else { return }
        let ids = selection
        apply("이동") { $0.moveNotes(ids, by: Point(dx, dy)) }
    }

    func setLinkStyle(kind: LinkKind? = nil, arrow: LinkArrow? = nil) {
        guard selection.count >= 2 else { return }
        let ids = selection
        apply("연결 모양") { $0.setLinkStyle(among: ids, kind: kind, arrow: arrow) }
    }

    // MARK: - 노트 드래그 (이동 / 연결)

    func noteDragGesture(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
            .onChanged { value in
                // 펜으로 긋는 중이면 handlePencil 이 맡는다
                if pencilLinking || pencilSelecting { return }
                // 연결 그리기 모드: 이동 대신 선 긋기
                if connectMode {
                    if linkDrag == nil { endEditing() }
                    linkDrag = LinkDrag(from: id, location: value.location)
                    return
                }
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
            .onEnded { value in
                if pencilLinking { return }
                if let drag = linkDrag {
                    linkDrag = nil
                    finishLinkDraw(from: drag.from, at: value.location)
                    return
                }
                finishNoteDrag(value)
            }
    }

    /// 선 긋기를 끝냈을 때: 다른 노트 위 → 연결(토글), 빈 곳 → 그 자리에 연결된 새 노트
    func finishLinkDraw(from source: String, at location: CGPoint) {
        let cam = liveCamera
        let p = cam.toCanvas(location, viewSize: viewSize)
        if let target = board.noteID(at: p, excluding: [source], height: noteHeight) {
            toggleLink(source, target)
            #if os(iOS)
            Haptics.tap()
            #endif
            return
        }
        // 너무 짧게 그은 선(원래 노트 근처)은 무시
        if let note = board.note(id: source) {
            let r = cam.toScreen(board.rect(of: note, height: noteHeight(source)), viewSize: viewSize)
            if r.insetBy(dx: -24, dy: -24).contains(location) { return }
        }
        createNote(atScreen: location, linkedFrom: source)
    }

    private func finishNoteDrag(_ value: DragGesture.Value) {
        guard let drag = noteDrag else { return }
        let cam = liveCamera
        noteDrag = nil

        // 노트 하나를 다른 노트 위에 놓으면: 이동하지 않고 연결을 토글 (Scapple 방식)
        if drag.ids.count == 1, let source = drag.ids.first,
           let target = board.noteID(
               at: cam.toCanvas(value.location, viewSize: viewSize), excluding: drag.ids, height: noteHeight)
        {
            toggleLink(source, target)
            return
        }

        let delta = Point(Double(value.translation.width / cam.zoom), Double(value.translation.height / cam.zoom))
        let snap = board.settings.gridSnap
        apply("이동") {
            $0.moveNotes(drag.ids, by: delta)
            if snap { $0.snapToGrid(drag.ids) }
        }
    }

    func toggleLink(_ a: String, _ b: String) {
        let arrow = Modifiers.option
        var result = Board.LinkToggleResult.unchanged
        apply("연결") {
            result = $0.toggleLink(between: a, and: b, kind: arrow ? .solid : .dotted, arrow: arrow ? .forward : .none)
        }
        switch result {
        case .added:
            linksMade += 1
            if linksMade <= 3 {
                showToast("연결했어요 · 선을 누르면 모양을 바꿀 수 있어요", systemImage: "link")
            } else {
                showToast("연결했어요", systemImage: "link")
            }
        case .removed: showToast("연결을 끊었어요", systemImage: "link.badge.plus")
        case .unchanged: break
        }
    }

    /// 옆 패널이 열려 화면이 좁아졌을 때 고른 노트가 가려지면 보이는 곳으로 옮긴다
    func keepSelectionVisible() {
        guard showStylePanel, let id = selection.first, let r = screenRects(liveCamera)[id] else { return }
        let overflow = r.maxX - (viewSize.width - 24)
        guard overflow > 0 else { return }
        withAnimation(.snappy) { camera.pan.width -= min(overflow, max(0, r.minX - 24)) }
    }

    func zoomToActualSize() {
        withAnimation(.snappy) {
            camera = camera.zoomed(to: 1, around: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2), viewSize: viewSize)
        }
    }

    func showToast(_ text: LocalizedStringKey, systemImage: String) {
        withAnimation(.snappy) { toast = Toast(text: text, systemImage: systemImage) }
    }

    // MARK: - 연결선 하나 고르기

    /// 화면 좌표 근처(손가락 14pt)의 연결선
    func linkHit(at location: CGPoint) -> String? {
        let rects = screenRects(liveCamera).mapValues(\.rect)
        return LinkGeometry.hitLink(at: Point(location.x, location.y), links: board.links, rects: rects, tolerance: 14)
    }

    var selectedLinkValue: BoardLink? {
        selectedLink.flatMap { id in board.links.first { $0.id == id } }
    }

    func applySelectedLinkStyle(_ change: LinkStyleChange) {
        guard let id = selectedLink else { return }
        apply("연결 모양") {
            $0.setLinkStyle(linkIDs: [id], kind: change.kind, arrow: change.arrow, color: change.color,
                            width: change.width, curved: change.curved)
        }
    }

    func deleteSelectedLink(_ id: String) {
        apply("연결 삭제") { $0.deleteLink(id: id) }
        selectedLink = nil
    }

    func linkBar(_ link: BoardLink) -> some View {
        LinkBar(
            link: link,
            onChange: applySelectedLinkStyle,
            onDelete: { deleteSelectedLink(link.id) },
            onClose: { selectedLink = nil }
        )
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - 선택 핸들 (너비 조절 · 연결)

    func resizeGesture(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .named(Self.space))
            .onChanged { value in
                // 끄는 동안은 화면에만 보여 주고, 손을 뗄 때 문서에 한 번 반영
                if resizing == nil, let note = board.note(id: id) {
                    resizing = Resizing(id: id, startWidth: note.w, width: note.w)
                }
                let w = (resizing?.startWidth ?? 0) + Double(value.translation.width / liveCamera.zoom)
                resizing?.width = max(w.rounded(), Note.minWidth)
            }
            .onEnded { _ in
                if let r = resizing { apply("너비 조절") { $0.setWidth(r.width, of: r.id) } }
                resizing = nil
            }
    }

    func linkHandleGesture(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .named(Self.space))
            .onChanged { value in linkDrag = LinkDrag(from: id, location: value.location) }
            .onEnded { value in
                linkDrag = nil
                finishLinkDraw(from: id, at: value.location)
            }
    }

    // MARK: - 빈 곳 드래그 (화면 이동 / 사각형 선택)

    var backgroundDragGesture: some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named(Self.space))
            .onChanged { value in
                // Apple Pencil 이면 UIKit 쪽(handlePencil)이 사각형 선택을 맡는다
                if pencilSelecting {
                    panDrag = .zero
                    return
                }
                if dragSelects {
                    if marquee == nil { endEditing() }
                    marquee = Marquee(start: value.startLocation, end: value.location)
                } else {
                    panDrag = value.translation
                }
            }
            .onEnded { value in
                if pencilSelecting {
                    pencilSelecting = false
                    panDrag = .zero
                    return
                }
                if let m = marquee {
                    finishMarquee(m)
                    marquee = nil
                } else {
                    camera.pan.width += value.translation.width
                    camera.pan.height += value.translation.height
                    panDrag = .zero
                }
            }
    }

    private func finishMarquee(_ m: Marquee) {
        let cam = liveCamera
        let a = cam.toCanvas(m.start, viewSize: viewSize)
        let b = cam.toCanvas(m.end, viewSize: viewSize)
        let area = Rect(x: min(a.x, b.x), y: min(a.y, b.y), w: abs(b.x - a.x), h: abs(b.y - a.y))
        let ids = board.noteIDs(intersecting: area, height: noteHeight)
        selection = Modifiers.shift ? selection.union(ids) : ids
        selectedRegion = nil
    }

    // MARK: - 확대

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

    #if os(iOS)
    // MARK: - iPad 전용 입력 (TouchExtras)

    /// 빈 곳을 길게 누르면 새 노트
    func longPressCreate(at point: CGPoint) {
        // 노트 위에서 길게 누른 건 새 노트가 아니다
        if board.noteID(at: liveCamera.toCanvas(point, viewSize: viewSize), height: noteHeight) != nil { return }
        lastLongPress = Date()
        createNote(atScreen: point)
        Haptics.tap()
    }

    /// Apple Pencil 드래그 → 사각형 선택
    func handlePencil(_ state: UIGestureRecognizer.State, at point: CGPoint) {
        switch state {
        case .began:
            endEditing()
            panDrag = .zero
            noteDrag = nil
            let p = liveCamera.toCanvas(point, viewSize: viewSize)
            if let source = board.noteID(at: p, height: noteHeight) {
                // 노트에서 시작한 펜 선 = 연결선 긋기
                pencilLinking = true
                linkDrag = LinkDrag(from: source, location: point)
            } else {
                pencilSelecting = true
                marquee = Marquee(start: point, end: point)
            }
        case .changed:
            if pencilLinking { linkDrag?.location = point } else { marquee?.end = point }
        case .ended:
            if pencilLinking, let drag = linkDrag {
                linkDrag = nil
                finishLinkDraw(from: drag.from, at: point)
            } else if let m = marquee {
                finishMarquee(m)
            }
            marquee = nil
            clearPencilFlagSoon()
        default:
            marquee = nil
            linkDrag = nil
            clearPencilFlagSoon()
        }
    }

    /// 같은 펜 움직임에 대한 SwiftUI 드래그 종료가 안 올 수도 있으니 잠시 뒤 정리
    private func clearPencilFlagSoon() {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            pencilSelecting = false
            pencilLinking = false
        }
    }

    /// 트랙패드·마우스 두 손가락 스크롤 → 화면 이동
    func handleTrackpadScroll(_ delta: CGSize) {
        camera.pan.width += delta.width
        camera.pan.height += delta.height
    }
    #endif

    func fitToContent() {
        guard let bounds = board.contentBounds(height: noteHeight) else { return }
        withAnimation(.snappy) { camera = .fitting(bounds, in: viewSize) }
    }

    // MARK: - 내보내기

    func exportPNG() {
        endEditing()
        guard let data = PNGExport.render(board: board, height: noteHeight) else { return }
        exportFile = ExportFile(data: data, contentType: .png)
        isExporting = true
    }

    func exportSVG() {
        endEditing()
        guard let svg = SVGExport.render(board, height: noteHeight) else { return }
        exportFile = ExportFile(data: Data(svg.utf8), contentType: .svg)
        isExporting = true
    }
}
