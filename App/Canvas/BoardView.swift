import ScatterCore
import SwiftUI

/// 보드 화면: 무한 캔버스 위에 영역 → 연결선 → 노트 순서로 그린다.
///
/// M1 범위: 보기 전용 + 팬/줌/전체 보기.
/// 노트 생성·편집·이동·연결은 M2 (docs/09-roadmap.md).
struct BoardView: View {
    @Binding var document: ScatterDocument

    @State private var camera = Camera()
    @State private var viewSize: CGSize = .zero
    /// 측정된 노트 크기 (줌 100% 기준). 높이는 텍스트에 따라 달라지므로 렌더 후 알 수 있다.
    @State private var noteSizes: [String: CGSize] = [:]

    @GestureState private var dragTranslation: CGSize = .zero
    @GestureState private var pinchScale: CGFloat = 1

    private var board: Board { document.board }

    /// 제스처 진행 중인 값까지 반영한 현재 카메라.
    private var liveCamera: Camera {
        Camera(
            pan: CGSize(
                width: camera.pan.width + dragTranslation.width,
                height: camera.pan.height + dragTranslation.height
            ),
            zoom: Camera.clamp(camera.zoom * pinchScale)
        )
    }

    var body: some View {
        let cam = liveCamera
        let rects = screenRects(cam)
        let visible = CGRect(origin: .zero, size: viewSize).insetBy(dx: -200, dy: -200)

        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(.background)
                .contentShape(Rectangle())
                .gesture(panGesture)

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

            // 뷰포트 컬링: 화면 근처의 노트만 뷰로 만든다.
            ForEach(board.notes) { note in
                if let r = rects[note.id], r.intersects(visible) {
                    NoteView(note: note, style: board.resolvedStyle(for: note))
                        .onGeometryChange(for: CGSize.self) { $0.size } action: { noteSizes[note.id] = $0 }
                        .scaleEffect(cam.zoom, anchor: .topLeading)
                        .offset(x: r.minX, y: r.minY)
                }
            }

            if board.notes.isEmpty {
                emptyHint
            }
        }
        .simultaneousGesture(zoomGesture)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { viewSize = $0 }
        .clipped()
        .toolbar { toolbarContent }
        .navigationTitle(board.meta.title)
    }

    // MARK: - 좌표

    private func screenRects(_ cam: Camera) -> [String: CGRect] {
        var result: [String: CGRect] = [:]
        result.reserveCapacity(board.notes.count)
        for note in board.notes where result[note.id] == nil {
            let h = Double(noteSizes[note.id]?.height ?? 32)
            result[note.id] = cam.toScreen(Rect(x: note.x, y: note.y, w: note.w, h: h), viewSize: viewSize)
        }
        return result
    }

    private var contentBounds: Rect? {
        let noteRects = board.notes.map { note in
            Rect(x: note.x, y: note.y, w: note.w, h: Double(noteSizes[note.id]?.height ?? 32))
        }
        let regionRects = board.regions.map { Rect(x: $0.x, y: $0.y, w: $0.w, h: $0.h) }
        return (noteRects + regionRects).reduce(nil) { acc, r in acc?.union(r) ?? r }
    }

    // MARK: - 제스처

    private var panGesture: some Gesture {
        DragGesture(minimumDistance: 1)
            .updating($dragTranslation) { value, state, _ in state = value.translation }
            .onEnded { value in
                camera.pan.width += value.translation.width
                camera.pan.height += value.translation.height
            }
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .updating($pinchScale) { value, state, _ in state = value.magnification }
            .onEnded { value in camera.zoom = Camera.clamp(camera.zoom * value.magnification) }
    }

    // MARK: - 화면 요소

    private var emptyHint: some View {
        VStack(spacing: 8) {
            Image(systemName: "scribble.variable")
                .font(.system(size: 36))
            Text("아직 노트가 없어요")
                .font(.headline)
            Text("노트 만들기는 다음 버전(M2)에서 추가됩니다.")
                .font(.subheadline)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            Text("\(Int((liveCamera.zoom * 100).rounded()))%")
                .monospacedDigit()
                .foregroundStyle(.secondary)

            Button("실제 크기", systemImage: "1.magnifyingglass") {
                withAnimation(.snappy) { camera.zoom = 1 }
            }
            .keyboardShortcut("0", modifiers: .command)

            Button("전체 보기", systemImage: "arrow.up.left.and.arrow.down.right") {
                guard let bounds = contentBounds else { return }
                withAnimation(.snappy) { camera = .fitting(bounds, in: viewSize) }
            }
            .keyboardShortcut("1", modifiers: .command)
        }
    }
}

/// 배경 영역.
private struct RegionView: View {
    let region: Region

    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill((Color(hex: region.color) ?? .blue).opacity(0.6))
            .overlay(alignment: .topLeading) {
                if let title = region.title {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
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
