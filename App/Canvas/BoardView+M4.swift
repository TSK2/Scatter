import ScatterCore
import SwiftUI

// M4: 배경 영역 · 정렬 · 스타일 · 검색 · 추가 내보내기
extension BoardView {
    /// 화면에 그릴 연결: 문서의 연결 + 선 긋기로 만드는 중인 새 노트의 연결
    var displayLinks: [BoardLink] {
        guard let source = pendingLinkFrom, let new = pendingNote else { return board.links }
        return board.links + [BoardLink(id: "pending", from: source, to: new.id)]
    }

    // MARK: - 이미지

    /// 이미지를 줄여서 `point`(화면 좌표)를 가운데로 하는 이미지 노트로 넣는다.
    func insertImage(_ data: Data, atScreen point: CGPoint) {
        guard let asset = ImageImport.makeAsset(from: data) else { return }
        endEditing()
        let w = min(240, Double(asset.width))
        let center = liveCamera.toCanvas(point, viewSize: viewSize)
        var newID: String?
        apply("이미지 넣기") {
            newID = $0.addImageNote(at: Point(center.x - w / 2, center.y - w * asset.aspect / 2), asset: asset, width: w)
        }
        if let newID { selection = [newID] }
    }

    // MARK: - 연결선 스타일

    /// 선택한 노트들 사이 연결선의 현재 모양 (첫 연결 기준)
    var selectedLinkSummary: LinkSummary? {
        guard selection.count >= 2 else { return nil }
        let inner = board.links.filter { selection.contains($0.from) && selection.contains($0.to) }
        guard let first = inner.first else { return nil }
        return LinkSummary(count: inner.count, kind: first.kind, arrow: first.arrow, color: first.color,
                           width: first.lineWidth, curved: first.isCurved)
    }

    func applyLinkStyle(_ change: LinkStyleChange) {
        let ids = selection
        apply("연결 모양") {
            $0.setLinkStyle(among: ids, kind: change.kind, arrow: change.arrow, color: change.color,
                            width: change.width, curved: change.curved)
        }
    }

    // MARK: - 배경 영역

    /// 빈 곳 한 번 탭: 영역 안이면 그 영역을 고르고, 아니면 선택 해제.
    func selectRegion(at screenPoint: CGPoint) {
        let p = liveCamera.toCanvas(screenPoint, viewSize: viewSize)
        selectedRegion = board.regionID(at: p)
    }

    /// 화면에 그릴 영역 사각형 (끌고 있거나 크기를 바꾸는 중이면 그 모습)
    func displayRect(of region: Region, cam: Camera) -> CGRect {
        var r = Rect(x: region.x, y: region.y, w: region.w, h: region.h)
        if let drag = regionDrag, drag.id == region.id {
            r.x += drag.translation.width / cam.zoom
            r.y += drag.translation.height / cam.zoom
        }
        if let resize = regionResize, resize.id == region.id {
            r = resize.frame
        }
        return cam.toScreen(r, viewSize: viewSize)
    }

    /// 선택한 영역 끌기: 영역과 그 안의 노트를 함께 옮긴다.
    func regionDragGesture(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
            .onChanged { value in
                if regionDrag == nil {
                    endEditing()
                    regionDrag = RegionDrag(
                        id: id,
                        carrying: board.noteIDs(inRegion: id, height: noteHeight),
                        translation: .zero
                    )
                }
                regionDrag?.translation = value.translation
            }
            .onEnded { value in
                guard let drag = regionDrag else { return }
                let zoom = liveCamera.zoom
                let delta = Point(Double(value.translation.width / zoom), Double(value.translation.height / zoom))
                apply("배경 영역 이동") { $0.moveRegion(drag.id, by: delta, carrying: drag.carrying) }
                regionDrag = nil
            }
    }

    /// 선택한 영역 오른쪽 아래 핸들로 크기 바꾸기
    func regionResizeGesture(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .named(Self.space))
            .onChanged { value in
                guard let region = board.region(id: id) else { return }
                let start = Rect(x: region.x, y: region.y, w: region.w, h: region.h)
                let zoom = liveCamera.zoom
                var frame = start
                frame.w = max(40, start.w + Double(value.translation.width / zoom))
                frame.h = max(40, start.h + Double(value.translation.height / zoom))
                regionResize = RegionResize(id: id, frame: frame)
            }
            .onEnded { _ in
                if let r = regionResize { apply("배경 영역 크기") { $0.setRegionFrame(r.id, to: r.frame) } }
                regionResize = nil
            }
    }

    func makeRegionFromSelection() {
        guard !selection.isEmpty else { return }
        let ids = selection
        var newID: String?
        apply("영역으로 묶기") { newID = $0.addRegion(around: ids, title: nil, height: noteHeight) }
        if let newID {
            selection = []
            selectedRegion = newID
            // 바로 이름을 붙일 수 있게 옆 패널(영역 제목 칸)을 연다
            showStylePanel = true
        }
    }

    // MARK: - 정렬 · 분배 · 쌓기 · 격자

    func align(_ edge: AlignEdge) {
        let ids = selection
        apply("정렬") { $0.align(ids, to: edge, height: noteHeight) }
    }

    func distribute(_ axis: LayoutAxis) {
        let ids = selection
        apply("균등 분배") { $0.distribute(ids, along: axis, height: noteHeight) }
    }

    func stackSelection() {
        let ids = selection
        apply("세로로 붙여 쌓기") { $0.stack(ids, height: noteHeight) }
    }

    func toggleGrid() {
        apply(board.settings.gridSnap ? "격자 끄기" : "격자 켜기") { $0.settings.gridSnap.toggle() }
    }

    // MARK: - 스타일

    var styleTarget: StylePanel.Target? {
        if let id = selectedRegion, selection.isEmpty, let region = board.region(id: id) {
            return .region(region)
        }
        guard let first = selection.sorted().first, let note = board.note(id: first) else { return nil }
        return .notes(
            current: board.resolvedStyle(for: note),
            presetName: note.overrides == nil ? note.style : nil,
            links: selectedLinkSummary
        )
    }

    func applyStyle(_ change: NoteStyleOverride) {
        let ids = selection
        apply("스타일") { $0.applyOverride(change, to: ids) }
    }

    func applyPreset(_ name: String?) {
        let ids = selection
        apply("프리셋 적용") { $0.applyPreset(name, to: ids) }
    }

    func savePreset(_ name: String) {
        guard let first = selection.sorted().first else { return }
        let ids = selection
        apply("프리셋 저장") { board in
            if let saved = board.savePreset(named: name, from: first) { board.applyPreset(saved, to: ids) }
        }
    }

    func deletePreset(_ name: String) {
        apply("프리셋 삭제") { $0.deletePreset(name) }
    }

    func setRegionColor(_ hex: String) {
        guard let id = selectedRegion else { return }
        apply("배경 영역 색") { $0.updateRegion(id, color: hex) }
    }

    func setRegionTitle(_ title: String) {
        guard let id = selectedRegion else { return }
        apply("배경 영역 제목") { $0.updateRegion(id, title: .some(title)) }
    }

    func deleteSelectedRegion() {
        guard let id = selectedRegion else { return }
        apply("배경 영역 삭제") { $0.deleteRegions([id]) }
        selectedRegion = nil
        showStylePanel = false
    }

    // MARK: - 검색

    var searchMatches: Set<String> {
        Set(board.noteIDs(matching: searchText))
    }

    /// 검색어 입력 후 Return: 찾은 노트를 모두 선택하고 화면에 맞춘다.
    func selectSearchMatches() {
        let ids = board.noteIDs(matching: searchText)
        guard !ids.isEmpty else { return }
        endEditing()
        selection = Set(ids)
        let rects = ids.compactMap { id in board.note(id: id).map { board.rect(of: $0, height: noteHeight(id)) } }
        if let first = rects.first {
            let bounds = rects.dropFirst().reduce(first) { $0.union($1) }
            withAnimation(.snappy) { camera = .fitting(bounds, in: viewSize, margin: 80) }
        }
    }

    // MARK: - 내보내기 (PDF · Markdown · OPML)

    func exportPDF() {
        endEditing()
        guard let data = PNGExport.renderPDF(board: board, height: noteHeight) else { return }
        exportFile = ExportFile(data: data, contentType: .pdf)
        isExporting = true
    }

    func writeThumbnail() {
        guard let fileURL, !board.notes.isEmpty else { return }
        DocumentThumbnail.write(board: board, height: noteHeight, to: fileURL)
    }

    func exportMarkdown(_ options: OutlineExport.Options? = nil) {
        endEditing()
        let options = options ?? OutlineExport.Options(title: documentTitle)
        exportFile = ExportFile(data: Data(OutlineExport.markdown(board, options: options).utf8), contentType: .markdownText)
        isExporting = true
    }

    func exportOPML(_ options: OutlineExport.Options? = nil) {
        endEditing()
        let options = options ?? OutlineExport.Options(title: documentTitle)
        exportFile = ExportFile(data: Data(OutlineExport.opml(board, options: options).utf8), contentType: .opml)
        isExporting = true
    }
}
