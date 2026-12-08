import ScatterCore
import SwiftUI

/// 보드 화면: 무한 캔버스 위에 영역 → 연결선 → 노트 순서로 그린다.
///
/// 조작 (docs/06-ui-ux.md)
/// - 빈 곳 더블클릭/더블탭: 새 노트 · 노트 더블클릭: 편집 · Return/Esc/빈 곳 클릭: 편집 끝
/// - 노트 드래그: 이동 (선택된 노트 전부) · 다른 노트 위에 놓기: 연결 토글 (⌥: 화살표 연결)
/// - ⇧/⌘ 클릭: 선택 추가 · Delete: 삭제 · ⌘Z / ⇧⌘Z: 실행 취소 / 다시 실행
/// - 빈 곳 드래그·두 손가락 스크롤: 화면 이동 · 핀치·⌘+스크롤: 확대/축소
struct BoardView: View {
    static let space = "board"

    @Binding var document: ScatterDocument
    @Environment(\.undoManager) var undoManager

    @State var camera = Camera()
    @State var viewSize: CGSize = .zero
    /// 측정된 노트 크기 (줌 100% 기준). 높이는 텍스트에 따라 달라지므로 렌더 후 알 수 있다.
    @State var noteSizes: [String: CGSize] = [:]
    @State var selection: Set<String> = []
    @State var editingID: String?
    /// 편집 중인 노트의 글자 (노트 ID로 보드에 반영)
    @State var editText = ""
    /// 편집을 시작하기 직전의 보드 (편집 전체를 실행 취소 1번으로 묶기 위해)
    @State var editStart: Board?
    @State var noteDrag: NoteDrag?
    @State var lastBackgroundTap: BackgroundTap?
    @State var undoBox = UndoBox()
    @State var pngFile: PNGFile?
    @State var isExportingPNG = false
    @FocusState var focusedNote: String?

    @GestureState var panTranslation: CGSize = .zero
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

    var board: Board { document.board }

    /// 제스처 진행 중인 값까지 반영한 현재 카메라.
    var liveCamera: Camera {
        Camera(
            pan: CGSize(
                width: camera.pan.width + panTranslation.width,
                height: camera.pan.height + panTranslation.height
            ),
            zoom: Camera.clamp(camera.zoom * pinchScale)
        )
    }

    var body: some View {
        let cam = liveCamera
        let rects = screenRects(cam)
        let visible = CGRect(origin: .zero, size: viewSize).insetBy(dx: -200, dy: -200)
        let dropTarget = currentDropTarget(cam)

        ZStack(alignment: .topLeading) {
            background

            #if os(macOS)
            ScrollWheelCatcher { dx, dy, command, point in handleScroll(dx: dx, dy: dy, zoom: command, at: point) }
                .allowsHitTesting(false)
            #endif

            ForEach(board.regions) { region in
                let r = cam.toScreen(Rect(x: region.x, y: region.y, w: region.w, h: region.h), viewSize: viewSize)
                if r.intersects(visible) {
                    RegionView(region: region)
                        .frame(width: region.w, height: region.h)
                        .scaleEffect(cam.zoom, anchor: .topLeading)
                        .offset(x: r.minX, y: r.minY)
                        .allowsHitTesting(false)
                }
            }

            LinkLayer(links: board.links, screenRects: rects, zoom: cam.zoom)
                .allowsHitTesting(false)

            // 뷰포트 컬링: 화면 근처의 노트만 뷰로 만든다. (편집 중인 노트는 항상 유지)
            ForEach(board.notes) { note in
                if let r = rects[note.id], r.intersects(visible) || note.id == editingID {
                    noteItem(note, isDropTarget: note.id == dropTarget)
                        .onGeometryChange(for: CGSize.self) { $0.size } action: { noteSizes[note.id] = $0 }
                        .scaleEffect(cam.zoom, anchor: .topLeading)
                        .offset(x: r.minX, y: r.minY)
                }
            }

            if board.notes.isEmpty {
                emptyHint
            }
        }
        .coordinateSpace(.named(Self.space))
        .simultaneousGesture(zoomGesture)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { viewSize = $0 }
        .clipped()
        .toolbar { toolbarContent }
        .navigationTitle(board.meta.title)
        .onAppear(perform: connectUndo)
        .onChange(of: undoManager) { connectUndo() }
        .onChange(of: focusedNote) { _, newValue in
            // 다른 곳을 눌러 포커스를 잃으면 편집 종료
            if newValue == nil, editingID != nil { endEditing() }
        }
        .fileExporter(
            isPresented: $isExportingPNG,
            document: pngFile,
            contentType: .png,
            defaultFilename: board.meta.title
        ) { _ in pngFile = nil }
    }

    // MARK: - 화면 요소

    private var background: some View {
        Rectangle()
            .fill(.background)
            .contentShape(Rectangle())
            .gesture(panGesture)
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
            // 주의: `$document.board.notes[index].text` 처럼 배열 위치로 바인딩하면
            // 편집 종료 때 노트가 삭제된 뒤 SwiftUI가 옛 위치를 읽어 크래시가 난다.
            // 그래서 편집 중 글자는 별도 상태(editText)에 두고 ID로 보드에 반영한다.
            NoteChrome(style: style, width: note.w, isSelected: true) {
                TextField("", text: $editText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .focused($focusedNote, equals: note.id)
                    .accessibilityIdentifier("note.editor")
                    .onChange(of: editText) { _, text in
                        if let id = editingID { document.board.setText(text, of: id) }
                    }
                    .onSubmit { endEditing() }
                    .onKeyPress(.escape) {
                        endEditing()
                        return .handled
                    }
            }
        } else {
            NoteView(
                note: note,
                style: style,
                isSelected: selection.contains(note.id),
                isDropTarget: isDropTarget
            )
            .accessibilityIdentifier("note")
            .onTapGesture(count: 2) { beginEditing(note.id) }
            .onTapGesture { tapNote(note.id) }
            .gesture(noteDragGesture(note.id))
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
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            Button("새 노트", systemImage: "plus") {
                createNote(atScreen: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2))
            }

            Button("삭제", systemImage: "trash") { deleteSelection() }
                .keyboardShortcut(.delete, modifiers: [])
                .disabled(selection.isEmpty || editingID != nil)

            Text("\(Int((liveCamera.zoom * 100).rounded()))%")
                .monospacedDigit()
                .foregroundStyle(.secondary)

            Button("실제 크기", systemImage: "1.magnifyingglass") {
                withAnimation(.snappy) {
                    camera = camera.zoomed(
                        to: 1, around: CGPoint(x: viewSize.width / 2, y: viewSize.height / 2), viewSize: viewSize)
                }
            }
            .keyboardShortcut("0", modifiers: .command)

            Button("전체 보기", systemImage: "arrow.up.left.and.arrow.down.right") { fitToContent() }
                .keyboardShortcut("1", modifiers: .command)

            Button("PNG로 내보내기", systemImage: "square.and.arrow.up") { exportPNG() }
                .disabled(board.notes.isEmpty)
        }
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
