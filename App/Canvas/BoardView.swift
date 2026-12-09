import PhotosUI
#if os(iOS)
import UIKit
#endif
import ScatterCore
import SwiftUI

/// 보드 화면: 무한 캔버스 위에 영역 → 연결선 → 노트 → 선택 핸들 순서로 그린다.
///
/// 조작 (docs/06-ui-ux.md)
/// - 빈 곳 두 번 클릭/탭: 새 노트 · 노트 두 번 클릭: 편집 · Return/Esc/빈 곳 클릭: 편집 끝
/// - 노트 드래그: 이동 (선택된 노트 전부) · 다른 노트 위에 놓기: 연결 토글 (⌥: 화살표 연결)
/// - 선택한 노트의 오른쪽 핸들: 너비 조절 · 아래 🔗 핸들을 다른 노트로 끌기: 연결 토글
/// - macOS 빈 곳 드래그: 사각형 선택 · iPad: 선택 모드를 켜면 사각형 선택, 끄면 화면 이동
/// - ⇧/⌘ 클릭: 선택 추가 · Delete: 삭제 · ⌘C/⌘X/⌘V/⌘D/⌘A · ⌘Z / ⇧⌘Z
/// - 두 손가락 스크롤: 화면 이동 · 핀치·⌘+스크롤: 확대/축소
struct BoardView: View {
    static let space = "board"

    @Binding var document: ScatterDocument
    /// 파일 이름 (확장자 빼고). 화면 제목·내보내기 이름에 쓴다
    var fileName: String?
    /// 문서 파일 위치 (미리보기 그림을 붙일 곳)
    var fileURL: URL?
    /// 연결을 몇 번 만들어 봤는지: 처음 몇 번만 "끌어서 잇기"·"선을 누르면…" 안내를 보여 준다
    @AppStorage("scatter.linksMade") var linksMade = 0
    @Environment(\.undoManager) var undoManager
    @Environment(\.colorScheme) var systemScheme

    @State var camera = Camera()
    @State var viewSize: CGSize = .zero
    /// 측정된 노트 크기 (줌 100% 기준). 높이는 텍스트에 따라 달라지므로 렌더 후 알 수 있다.
    @State var noteSizes: [String: CGSize] = [:]
    @State var selection: Set<String> = []
    @State var editingID: String?
    /// 편집 중인 글자. 문서에는 편집이 끝날 때 한 번에 반영한다.
    @State var editText = ""
    /// 새로 만들어 편집 중인 노트. 글자를 쓰고 편집을 끝내야 문서에 들어간다.
    @State var pendingNote: Note?
    /// 새 노트를 선 긋기로 만들었을 때, 함께 연결할 원래 노트
    @State var pendingLinkFrom: String?
    /// 켜면 노트에서 끌 때 이동 대신 연결선을 긋는다 (손가락·펜으로 인식 안 되는 스타일러스용)
    @State var connectMode = false
    /// Apple Pencil 로 노트에서 선을 긋는 중
    @State var pencilLinking = false
    @State var noteDrag: NoteDrag?
    @State var lastBackgroundTap: BackgroundTap?
    @State var panDrag: CGSize = .zero
    @State var marquee: Marquee?
    @State var resizing: Resizing?
    @State var linkDrag: LinkDrag?
    /// iPad: 켜면 빈 곳 드래그가 화면 이동 대신 사각형 선택
    @State var selectMode = false
    /// Apple Pencil 로 사각형 선택 중 (같은 펜 움직임으로 화면이 이동하지 않게)
    @State var pencilSelecting = false
    /// 마지막으로 길게 눌러 노트를 만든 시각
    @State var lastLongPress: Date?
    /// 같은 클립을 여러 번 붙여넣을 때 조금씩 비켜 놓기 위한 횟수
    @State var pasteCount = 0
    /// 선택한 배경 영역 (노트 선택과 동시에 쓰지 않는다)
    @State var selectedRegion: String?
    @State var regionDrag: RegionDrag?
    @State var regionResize: RegionResize?
    @State var searchText = ""
    @State var showStylePanel = false
    @State var outlinePreview: OutlinePreview.Format?
    /// 탭해서 고른 연결선 하나 (노트·영역 선택과 동시에 쓰지 않는다)
    @State var selectedLink: String?
    /// 잠깐 뜨는 알림 (연결됨 · 연결 끊김)
    @State var toast: Toast?

    struct Toast: Equatable {
        var text: LocalizedStringKey
        var systemImage: String
        var id = UUID()
        static func == (a: Toast, b: Toast) -> Bool { a.id == b.id }
    }
    @State var showPhotoPicker = false
    @State var photoItem: PhotosPickerItem?
    @State var showImageImporter = false
    @State var exportFile: ExportFile?
    @State var isExporting = false

    @GestureState var pinchScale: CGFloat = 1

    struct NoteDrag: Equatable {
        var ids: Set<String>
        var translation: CGSize
        /// 포인터 위치 (보드 좌표계 = 화면 좌표)
        var location: CGPoint
    }

    struct BackgroundTap: Equatable {
        var time: Date
        var location: CGPoint
    }

    struct Marquee: Equatable {
        var start: CGPoint
        var end: CGPoint
        var rect: CGRect {
            CGRect(x: min(start.x, end.x), y: min(start.y, end.y),
                   width: abs(end.x - start.x), height: abs(end.y - start.y))
        }
    }

    struct Resizing: Equatable {
        var id: String
        var startWidth: Double
        var width: Double
    }

    struct RegionDrag: Equatable {
        var id: String
        /// 영역과 함께 움직이는 노트들
        var carrying: Set<String>
        var translation: CGSize
    }

    struct RegionResize: Equatable {
        var id: String
        var frame: Rect
    }

    struct LinkDrag: Equatable {
        var from: String
        var location: CGPoint
    }

    var board: Board { document.board }

    /// 화면 제목·내보내기 제목: 파일 이름이 있으면 파일 이름 (보드 안 제목은 새 문서에서 "제목 없음"이라 헷갈림)
    var documentTitle: String { fileName ?? board.meta.title }

    /// 보드 배경색 (없으면 시스템 기본)
    var boardBackground: AnyShapeStyle {
        board.settings.background.flatMap { Color(hex: $0) }.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.background)
    }
    var boardScheme: ColorScheme {
        guard let hex = board.settings.background, let light = Color.isLight(hex: hex) else { return systemScheme }
        return light ? .light : .dark
    }

    /// 화면에 그릴 노트: 문서의 노트 + 조절 중인 너비 + 새로 만드는 중인 노트
    var displayNotes: [Note] {
        var notes = board.notes
        if let r = resizing, let i = notes.firstIndex(where: { $0.id == r.id }) {
            notes[i].w = r.width
        }
        if let pendingNote { notes.append(pendingNote) }
        return notes
    }

    /// 빈 곳 드래그가 사각형 선택인지 (아니면 화면 이동)
    var dragSelects: Bool {
        #if os(macOS)
        true
        #else
        selectMode
        #endif
    }

    /// 제스처 진행 중인 값까지 반영한 현재 카메라.
    var liveCamera: Camera {
        Camera(
            pan: CGSize(width: camera.pan.width + panDrag.width, height: camera.pan.height + panDrag.height),
            zoom: Camera.clamp(camera.zoom * pinchScale)
        )
    }

    var body: some View {
        let cam = liveCamera
        let rects = screenRects(cam)
        let visible = CGRect(origin: .zero, size: viewSize).insetBy(dx: -200, dy: -200)
        let dropTarget = currentDropTarget(cam)

        chrome(
            canvasStack(cam: cam, rects: rects, visible: visible, dropTarget: dropTarget)
                // 보드 배경색이 밝은지 어두운지에 맞춰 기본 글자·선 색이 바뀌게 (툴바는 시스템 그대로)
                .environment(\.colorScheme, boardScheme)
        )
        .coordinateSpace(.named(Self.space))
        .simultaneousGesture(zoomGesture)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { new in
            // 화면 크기가 바뀌어도(옆 패널 열기·화면 회전) 왼쪽 위를 고정해 노트가 옆으로 밀리지 않게
            if viewSize != .zero {
                camera.pan.width += (viewSize.width - new.width) / 2
                camera.pan.height += (viewSize.height - new.height) / 2
            }
            viewSize = new
            keepSelectionVisible()
        }
        .clipped()
        // 주의: toolbar 는 inspector 뒤에 붙여야 보드 화면 툴바로 남는다 (앞에 붙이면 툴바가 사라짐)
        .inspector(isPresented: $showStylePanel) {
            Group {
                    StylePanel(
                        target: styleTarget ?? .board(board.settings),
                        presets: board.presetNames,
                        onOverride: applyStyle,
                        onApplyPreset: applyPreset,
                        onSavePreset: savePreset,
                        onDeletePreset: deletePreset,
                        onLinkStyle: applyLinkStyle,
                        onRegionColor: setRegionColor,
                        onRegionTitle: setRegionTitle,
                        onDeleteRegion: deleteSelectedRegion,
                        onBackground: { hex in apply("배경색") { $0.settings.background = hex } },
                        onPattern: { p in apply("배경 무늬") { $0.settings.pattern = p == .none ? nil : p } }
                    )
                    .id(selectedRegion ?? (styleTarget == nil ? "board" : "notes"))
            }
            .inspectorColumnWidth(min: 300, ideal: 340, max: 420)
        }
        .toolbar { toolbarContent }
        // 보드가 바뀌고 2초 동안 조용하면 문서 목록용 미리보기 그림을 새로 그린다
        .task(id: board.meta.updatedAt) {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            writeThumbnail()
        }
        .onDisappear { writeThumbnail() }
        .sheet(item: $outlinePreview) { format in
            OutlinePreview(
                board: board,
                title: documentTitle,
                format: format,
                onSave: { chosen, options in
                    outlinePreview = nil
                    // 시트가 닫힌 뒤에 저장 창을 띄운다 (겹치면 저장 창이 안 뜸)
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(450))
                        chosen == .markdown ? exportMarkdown(options) : exportOPML(options)
                    }
                },
                onClose: { outlinePreview = nil }
            )
        }
        .searchable(text: $searchText, prompt: Text("노트 검색"))
        .onSubmit(of: .search) { selectSearchMatches() }
        .navigationTitle(documentTitle)
        .focusedSceneValue(\.boardActions, boardActions)
        .dropDestination(for: DroppedImage.self) { items, location in
            for (i, item) in items.enumerated() {
                insertImage(item.data, atScreen: CGPoint(x: location.x + CGFloat(i * 24), y: location.y + CGFloat(i * 24)))
            }
            return !items.isEmpty
        }
        #if DEBUG && os(iOS)
        .onAppear {
            // UI 테스트용: 기기에서는 테스트 러너가 클립보드를 쓸 수 없어서 앱이 직접 그림을 올려 둔다
            if ProcessInfo.processInfo.environment["SCATTER_TEST_PASTE_IMAGE"] == "1" {
                UIPasteboard.general.image = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 200)).image { ctx in
                    UIColor.systemRed.setFill()
                    ctx.fill(CGRect(x: 0, y: 0, width: 300, height: 200))
                }
            }
        }
        #endif
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { @MainActor in
                if let data = try? await item.loadTransferable(type: Data.self) {
                    insertImage(data, atScreen: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2))
                }
                photoItem = nil
            }
        }
        .fileImporter(isPresented: $showImageImporter, allowedContentTypes: [.image]) { result in
            guard case let .success(url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let data = try? Data(contentsOf: url) {
                insertImage(data, atScreen: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2))
            }
        }
        .fileExporter(
            isPresented: $isExporting,
            document: exportFile,
            contentType: exportFile?.contentType ?? .png,
            defaultFilename: documentTitle
        ) { _ in exportFile = nil }
    }

    // MARK: - 캔버스 · 바깥 장식 (본문이 길면 컴파일러가 형식 검사를 못 끝내서 나눔)

    @ViewBuilder
    private func canvasStack(cam: Camera, rects: [String: CGRect], visible: CGRect, dropTarget: String?) -> some View {
        ZStack(alignment: .topLeading) {
            background

            #if os(macOS)
            ScrollWheelCatcher { dx, dy, command, point in handleScroll(dx: dx, dy: dy, zoom: command, at: point) }
                .allowsHitTesting(false)
            #endif

            // 배경 영역: 선택한 영역만 손가락/마우스를 받는다 (나머지 영역 위에서는 화면 이동이 그대로 됨)
            ForEach(board.regions) { region in
                let r = displayRect(of: region, cam: cam)
                if r.intersects(visible) {
                    let isSelected = selectedRegion == region.id
                    RegionView(region: region, isSelected: isSelected)
                        .frame(width: r.width / cam.zoom, height: r.height / cam.zoom)
                        .scaleEffect(cam.zoom, anchor: .topLeading)
                        .offset(x: r.minX, y: r.minY)
                        .allowsHitTesting(isSelected)
                        .gesture(regionDragGesture(region.id))
                        .simultaneousGesture(
                            SpatialTapGesture(coordinateSpace: .named(Self.space))
                                .onEnded { handleBackgroundTap(at: $0.location) }
                        )
                        .accessibilityIdentifier("region")
                }
            }

            LinkLayer(links: displayLinks, screenRects: rects, zoom: cam.zoom, selectedID: selectedLink)
                .allowsHitTesting(false)

            // 뷰포트 컬링: 화면 근처의 노트만 뷰로 만든다. (편집 중인 노트는 항상 유지)
            ForEach(displayNotes) { note in
                if let r = rects[note.id], r.intersects(visible) || note.id == editingID {
                    noteItem(note, isDropTarget: note.id == dropTarget)
                        .onGeometryChange(for: CGSize.self) { $0.size } action: { noteSizes[note.id] = $0 }
                        .scaleEffect(cam.zoom, anchor: .topLeading)
                        .offset(x: r.minX, y: r.minY)
                }
            }

            selectionHandles(rects)
            regionHandle(cam)
            overlays(rects)

            if displayNotes.isEmpty {
                emptyHint
            }

            #if DEBUG
            // UI 테스트용: 실행 취소 기록 상태 (화면에는 안 보임)
            Text(verbatim: "undo=\(undoManager?.undoActionName ?? "nil")|can=\(undoManager?.canUndo == true)|links=\(board.links.count)|notes=\(board.notes.count)|images=\(board.assets.count)|border=\(board.notes.last.map { board.resolvedStyle(for: $0).border.rawValue } ?? "-")|size=\(board.notes.last.map { Int(board.resolvedStyle(for: $0).fontSize) } ?? 0)|selLink=\(selectedLink != nil)|panel=\(showStylePanel)|bg=\(board.settings.background ?? "-")|pat=\(board.settings.pattern?.rawValue ?? "-")|font=\(board.notes.last.map { board.resolvedStyle(for: $0).font } ?? "-")|text=\(board.notes.last?.text ?? "-")|line=\(board.links.first.map { "\($0.kind.rawValue),\($0.isCurved ? "curved" : "straight"),\($0.lineWidth)" } ?? "-")")
                .font(.system(size: 1))
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityIdentifier("debug.undo")
            #endif
        }
    }

    @ViewBuilder
    private func chrome<Content: View>(_ content: Content) -> some View {
        content
        #if os(iOS)
        // 펜·트랙패드·길게 누르기는 노트 위에서 시작해도 받도록 화면 전체에 붙인다
        .modifier(TouchExtras(
            onLongPress: { longPressCreate(at: $0) },
            onPencil: { state, point in handlePencil(state, at: point) },
            onScroll: { handleTrackpadScroll($0) }
        ))
        .overlay(alignment: .bottom) {
            VStack(spacing: 10) {
                if let link = selectedLinkValue {
                    linkBar(link)
                } else if connectMode {
                    Label("노트에서 다른 노트로 선을 그으면 연결, 빈 곳으로 그으면 새 노트가 이어져요", systemImage: "scribble")
                        .font(.callout)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.regularMaterial, in: Capsule())
                        .allowsHitTesting(false)
                        .accessibilityIdentifier("hint.connectMode")
                }
                // 글자 편집 중에는 숨긴다: 키보드를 따라 올라와 노트를 가리기 때문 (키보드 위 막대가 대신함)
                if editingID == nil {
                    ActionBar(
                        selectMode: $selectMode,
                        connectMode: $connectMode,
                        onNewNote: { createNote(atScreen: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2)) },
                        onUndo: { endEditing(); undoManager?.undo() },
                        onRedo: { endEditing(); undoManager?.redo() },
                        onGroup: { makeRegionFromSelection() },
                        canGroup: !selection.isEmpty
                    )
                    .transition(.opacity)
                }
            }
            .padding(.bottom, 16)
        }
        #else
        .overlay(alignment: .bottom) {
            if let link = selectedLinkValue { linkBar(link).padding(.bottom, 16) }
        }
        #endif
        .overlay(alignment: .bottom) {
            // 알림은 아래쪽(동작 바 위)에: 위쪽에 띄우면 제목 노트와 선을 가렸다
            if let toast {
                ToastView(text: toast.text, systemImage: toast.systemImage)
                    .padding(.bottom, 92)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: toast.id) {
                        try? await Task.sleep(for: .seconds(1.4))
                        withAnimation { self.toast = nil }
                    }
            }
        }
        .onChange(of: selection) { _, new in if !new.isEmpty { selectedLink = nil } }
        .onChange(of: selectedRegion) { _, new in if new != nil { selectedLink = nil } }
        .onChange(of: editingID) { _, new in if new != nil { selectedLink = nil } }
    }

    // MARK: - 화면 요소

    private var background: some View {
        Rectangle()
            .fill(boardBackground)
            .overlay { BoardPatternLayer(pattern: board.settings.pattern ?? .none, camera: liveCamera) }
            .contentShape(Rectangle())
            .gesture(backgroundDragGesture)
            // 한 번 탭 / 두 번 탭을 직접 구분한다. (SwiftUI의 count: 2 탭 제스처는
            // 한 번 탭 제스처와 같이 붙이면 iPad에서 인식되지 않았다)
            .simultaneousGesture(
                SpatialTapGesture(coordinateSpace: .named(Self.space))
                    .onEnded { handleBackgroundTap(at: $0.location) }
            )
    }

    @ViewBuilder
    private func noteItem(_ note: Note, isDropTarget: Bool) -> some View {
        let style = board.resolvedStyle(for: note)
        if note.id == editingID {
            // 편집 중 글자는 editText 에 두고, 편집이 끝날 때 문서에 한 번 반영한다.
            // (배열 위치 바인딩은 노트 삭제 후 크래시, 문서에 바로 쓰면 글자마다 실행 취소 기록이 생긴다)
            NoteChrome(
                style: style,
                width: note.w,
                image: note.image.flatMap { key in board.assets[key].flatMap { ImageCache.shared.image(key: key, asset: $0) } },
                isSelected: true
            ) {
                NoteTextEditor(
                    text: editorBinding(for: note.id),
                    fontSize: CGFloat(style.fontSize),
                    textColorHex: style.textColor,
                    fillHex: style.fill,
                    fontName: style.font,
                    onCommit: endEditing,
                    onNext: commitAndNext
                )
            }
        } else {
            NoteView(
                note: note,
                style: style,
                asset: note.image.flatMap { board.assets[$0] },
                isSelected: selection.contains(note.id),
                isDropTarget: isDropTarget,
                plainHint: true
            )
            .background {
                if !searchText.isEmpty, searchMatches.contains(note.id) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.yellow.opacity(0.4)).padding(-3)
                }
            }
            .accessibilityIdentifier("note")
            #if os(iOS)
            .hoverEffect(.highlight) // 트랙패드·마우스 포인터
            #endif
            .onTapGesture(count: 2) { beginEditing(note.id) }
            .onTapGesture { tapNote(note.id) }
            .gesture(noteDragGesture(note.id))
        }
    }

    /// 노트 하나가 선택돼 있을 때: 오른쪽 너비 핸들, 아래 연결 핸들 (화면 크기 고정, 터치 영역 44pt)
    @ViewBuilder
    private func selectionHandles(_ rects: [String: CGRect]) -> some View {
        if selection.count == 1, let id = selection.first, editingID == nil, noteDrag == nil,
           let r = rects[id]
        {
            Capsule()
                .fill(Color.accentColor)
                .frame(width: 6, height: 22)
                .frame(width: 28, height: 44)
                .contentShape(Rectangle())
                .position(x: r.maxX + 3, y: r.midY)
                .gesture(resizeGesture(id))
                .accessibilityIdentifier("handle.resize")
                .accessibilityLabel("너비 조절")

            // 주의: 끄는 동안 핸들을 화면에서 빼면 진행 중인 드래그가 취소된다 → 투명하게만 숨긴다
            Image(systemName: "link.circle.fill")
                .font(.system(size: 20))
                .foregroundStyle(.white, Color.accentColor)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .opacity(linkDrag == nil ? 1 : 0)
                .position(x: r.midX, y: r.maxY + 18)
                .gesture(linkHandleGesture(id))
                .accessibilityIdentifier("handle.link")
                .accessibilityLabel("연결 핸들")

            // 처음 쓰는 사람을 위해: 연결이 하나도 없을 때만 고리 아래에 설명을 붙인다
            if linksMade < 3, linkDrag == nil {
                Text("끌어서 잇기")
                    .font(.caption2.weight(.medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.accentColor, in: Capsule())
                    .foregroundStyle(.white)
                    .position(x: r.midX, y: r.maxY + 44)
                    .allowsHitTesting(false)
            }
        }
    }

    /// 선택한 배경 영역의 오른쪽 아래 크기 핸들
    @ViewBuilder
    private func regionHandle(_ cam: Camera) -> some View {
        if let id = selectedRegion, regionDrag == nil, let region = board.region(id: id) {
            let r = displayRect(of: region, cam: cam)
            Image(systemName: "arrow.up.left.and.arrow.down.right.circle.fill")
                .font(.system(size: 20))
                .foregroundStyle(.white, Color.accentColor)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .position(x: r.maxX, y: r.maxY)
                .gesture(regionResizeGesture(id))
                .accessibilityIdentifier("handle.regionResize")
                .accessibilityLabel("배경 영역 크기")
        }
    }

    /// 드래그 중 임시 표시: 연결 핸들에서 나온 선, 사각형 선택 영역
    @ViewBuilder
    private func overlays(_ rects: [String: CGRect]) -> some View {
        if let drag = linkDrag, let r = rects[drag.from] {
            Path { p in
                p.move(to: CGPoint(x: r.midX, y: r.midY))
                p.addLine(to: drag.location)
            }
            .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))
            .allowsHitTesting(false)
        }
        if let m = marquee {
            let r = m.rect
            Rectangle()
                .fill(Color.accentColor.opacity(0.1))
                .stroke(Color.accentColor, lineWidth: 1)
                .frame(width: r.width, height: r.height)
                .offset(x: r.minX, y: r.minY)
                .allowsHitTesting(false)
        }
    }

    private var emptyHint: some View {
        VStack(spacing: 8) {
            Image(systemName: "scribble.variable")
                .font(.system(size: 36))
            Text("아직 노트가 없어요")
                .font(.headline)
            Text("빈 곳을 두 번 눌러 노트를 만들어 보세요.")
                .font(.subheadline)
            #if os(iOS)
            Text("이으려면 노트를 끌어 다른 노트 위에 놓거나, 아래 '선 긋기'를 켜고 선을 그으세요.")
                .font(.subheadline)
            #else
            Text("이으려면 노트를 끌어 다른 노트 위에 놓거나, 노트 아래 고리를 끌어 다른 노트에 놓으세요.")
                .font(.subheadline)
            #endif
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            // iPad·iPhone 에서는 새 노트·선택 모드가 화면 아래 동작 바에 있다
            #if os(macOS)
            Button("새 노트", systemImage: "plus") {
                createNote(atScreen: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2))
            }
            #endif

            Button("삭제", systemImage: "trash") { deleteSelection() }
                .keyboardShortcut(.delete, modifiers: [])
                .disabled((selection.isEmpty && selectedRegion == nil && selectedLink == nil) || editingID != nil)

            Menu("이미지 넣기", systemImage: "photo.badge.plus") {
                Button("사진에서 고르기", systemImage: "photo.on.rectangle") { showPhotoPicker = true }
                Button("파일에서 가져오기", systemImage: "folder") { showImageImporter = true }
                Button("붙여넣기", systemImage: "doc.on.clipboard") { paste() }
            }
            .accessibilityIdentifier("menu.image")

            editMenu
            arrangeMenu

            // 스타일 패널은 오른쪽 옆 칸(inspector)에 붙어서 보드를 가리지 않는다
            Button("스타일", systemImage: "paintpalette") { showStylePanel.toggle() }
                .accessibilityIdentifier("button.style")

            #if os(iOS)
            // 아이콘만으로는 뜻을 몰라서(사용자 테스트) 배율을 글자로 보여 주는 메뉴 하나로 묶었다
            Menu {
                Button("실제 크기 (100%)", systemImage: "1.magnifyingglass") { zoomToActualSize() }
                    .keyboardShortcut("0", modifiers: .command)
                Button("전체 보기", systemImage: "arrow.up.left.and.arrow.down.right") { fitToContent() }
                    .keyboardShortcut("1", modifiers: .command)
            } label: {
                Text("\(Int((liveCamera.zoom * 100).rounded()))%")
                    .monospacedDigit()
            }
            .accessibilityLabel("보기 배율")
            .accessibilityIdentifier("menu.zoom")
            #else
            Text("\(Int((liveCamera.zoom * 100).rounded()))%")
                .monospacedDigit()
                .foregroundStyle(.secondary)

            Button("실제 크기", systemImage: "1.magnifyingglass") { zoomToActualSize() }
                .keyboardShortcut("0", modifiers: .command)
                .help("실제 크기 (⌘0)")

            Button("전체 보기", systemImage: "arrow.up.left.and.arrow.down.right") { fitToContent() }
                .keyboardShortcut("1", modifiers: .command)
                .help("전체 보기 (⌘1)")
            #endif

            Menu("내보내기", systemImage: "square.and.arrow.up") {
                Button("PNG 이미지") { exportPNG() }
                Button("SVG 벡터") { exportSVG() }
                Button("PDF 문서") { exportPDF() }
                Divider()
                Button("목차로 (Markdown)…") { endEditing(); outlinePreview = .markdown }
                Button("목차로 (OPML)…") { endEditing(); outlinePreview = .opml }
            }
            .disabled(board.notes.isEmpty)
        }
    }

    /// 터치 사용자를 위한 편집 메뉴 (키보드 단축키는 메뉴 막대 명령에 있음)
    private var editMenu: some View {
        Menu("편집", systemImage: "ellipsis.circle") {
            Button("복사하기", systemImage: "doc.on.doc") { copySelection() }
                .disabled(selection.isEmpty)
            Button("오려두기", systemImage: "scissors") { cutSelection() }
                .disabled(selection.isEmpty)
            Button("붙여넣기", systemImage: "doc.on.clipboard") { paste() }
            Button("복제", systemImage: "plus.square.on.square") { duplicateSelection() }
                .disabled(selection.isEmpty)
            Button("모두 선택", systemImage: "checkmark.circle") { selectAll() }
                .disabled(board.notes.isEmpty)
            Button("영역으로 묶기", systemImage: "square.dashed.inset.filled") { makeRegionFromSelection() }
                .disabled(selection.isEmpty)
            Divider()
            Menu("연결 모양") {
                Button("점선") { setLinkStyle(kind: .dotted) }
                Button("파선") { setLinkStyle(kind: .dashed) }
                Button("실선") { setLinkStyle(kind: .solid) }
                Divider()
                Button("곡선으로") { applyLinkStyle(LinkStyleChange(curved: true)) }
                Button("직선으로") { applyLinkStyle(LinkStyleChange(curved: false)) }
                Divider()
                Button("화살표 없음") { setLinkStyle(arrow: LinkArrow.none) }
                Button("화살표 →") { setLinkStyle(arrow: .forward) }
                Button("화살표 ←") { setLinkStyle(arrow: .backward) }
                Button("양방향 화살표 ↔") { setLinkStyle(arrow: .both) }
            }
            .disabled(selection.count < 2)
        }
        // "…" 아이콘은 뜻을 몰라서(사용자 테스트) 글자로
        .labelStyle(.titleOnly)
        .accessibilityIdentifier("menu.edit")
    }

    /// 정렬·분배·쌓기·배경 영역·격자
    private var arrangeMenu: some View {
        Menu("정렬", systemImage: "align.horizontal.left") {
            Section("정렬") {
                Button("왼쪽", systemImage: "align.horizontal.left") { align(.left) }
                Button("가로 가운데", systemImage: "align.horizontal.center") { align(.centerX) }
                Button("오른쪽", systemImage: "align.horizontal.right") { align(.right) }
                Button("위", systemImage: "align.vertical.top") { align(.top) }
                Button("세로 가운데", systemImage: "align.vertical.center") { align(.centerY) }
                Button("아래", systemImage: "align.vertical.bottom") { align(.bottom) }
            }
            .disabled(selection.count < 2)
            Section("배치") {
                Button("가로로 균등 분배", systemImage: "distribute.horizontal.center") { distribute(.horizontal) }
                    .disabled(selection.count < 3)
                Button("세로로 균등 분배", systemImage: "distribute.vertical.center") { distribute(.vertical) }
                    .disabled(selection.count < 3)
                Button("세로로 붙여 쌓기", systemImage: "square.stack") { stackSelection() }
                    .disabled(selection.count < 2)
            }
            Section {
                Button("영역으로 묶기", systemImage: "square.dashed.inset.filled") { makeRegionFromSelection() }
                    .disabled(selection.isEmpty)
                Toggle("격자에 맞추기", systemImage: "grid", isOn: Binding(get: { board.settings.gridSnap }, set: { _ in toggleGrid() }))
            }
        }
        // 아이콘이 그래프처럼 보여서(사용자 테스트) 글자로 보여 준다
        .labelStyle(.titleOnly)
        .accessibilityIdentifier("menu.arrange")
    }

    /// 메뉴 막대 명령에 넘겨줄 동작들
    private var boardActions: BoardActions {
        BoardActions(
            hasSelection: !selection.isEmpty,
            selectionCount: selection.count,
            isEditing: editingID != nil,
            hasNotes: !board.notes.isEmpty,
            cut: cutSelection,
            copy: copySelection,
            paste: paste,
            duplicate: duplicateSelection,
            selectAll: selectAll,
            delete: deleteSelection,
            setLinkKind: { setLinkStyle(kind: $0) },
            setArrow: { setLinkStyle(arrow: $0) },
            setCurved: { applyLinkStyle(LinkStyleChange(curved: $0)) },
            nudge: { nudgeSelection(dx: $0, dy: $1) },
            align: align,
            distribute: distribute,
            stack: stackSelection,
            makeRegion: makeRegionFromSelection,
            gridOn: board.settings.gridSnap,
            toggleGrid: toggleGrid,
            exportPNG: exportPNG,
            exportSVG: exportSVG,
            exportPDF: exportPDF,
            // 메뉴 막대에서도 목차 미리보기를 거친다
            exportMarkdown: { endEditing(); outlinePreview = .markdown },
            exportOPML: { endEditing(); outlinePreview = .opml }
        )
    }
}

#Preview {
    BoardView(document: .constant(ScatterDocument(board: .preview)))
}

extension Board {
    /// 미리보기용 샘플 보드.
    static var preview: Board {
        Board(
            title: "미리보기",
            styles: ["title": NoteStyle(fill: "#FFF6D5", stroke: "#D4A72C", border: .rounded, fontSize: 18)],
            notes: [
                Note(id: "a", x: -200, y: -20, w: 180, text: "**Scatter**", style: "title"),
                Note(id: "b", x: 60, y: -90, text: "생각을 흩뿌리고"),
                Note(id: "c", x: 60, y: 40, text: "선으로 *잇고*"),
                Note(id: "d", x: 300, y: 40, text: "묶어서 정리한다"),
            ],
            links: [
                BoardLink(from: "a", to: "b"),
                BoardLink(from: "a", to: "c"),
                BoardLink(from: "c", to: "d", kind: .solid, arrow: .forward),
            ],
            regions: [Region(x: 40, y: -110, w: 440, h: 220, title: "흐름")]
        )
    }
}
