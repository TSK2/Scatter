import ImageIO
import ScatterCore
import SwiftUI
import UniformTypeIdentifiers

/// 보드 전체를 PNG 이미지로 만든다. 화면 줌·다크 모드와 상관없이 흰 배경, 100% 크기 × 2배 해상도.
@MainActor
enum PNGExport {
    static let margin: Double = 24

    static func render(board: Board, height: @escaping (String) -> Double, scale: CGFloat = 2) -> Data? {
        guard let bounds = board.contentBounds(height: height) else { return nil }
        let origin = CGPoint(x: -bounds.x + margin, y: -bounds.y + margin)

        let content = BoardSnapshot(board: board, height: height, origin: origin)
            .frame(width: bounds.w + margin * 2, height: bounds.h + margin * 2)
            .background(Color.white)
            .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: content)
        renderer.scale = scale
        guard let image = renderer.cgImage else { return nil }
        return pngData(image)
    }

    private static func pngData(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return data as Data
    }
}

/// 내보내기용 정적 보드 (제스처 없음, 줌 1).
private struct BoardSnapshot: View {
    let board: Board
    let height: (String) -> Double
    let origin: CGPoint

    var body: some View {
        let rects = Dictionary(
            board.notes.map { note in
                (note.id, CGRect(x: origin.x + note.x, y: origin.y + note.y, width: note.w, height: height(note.id)))
            },
            uniquingKeysWith: { first, _ in first }
        )

        ZStack(alignment: .topLeading) {
            ForEach(board.regions) { region in
                RegionView(region: region)
                    .frame(width: region.w, height: region.h)
                    .offset(x: origin.x + region.x, y: origin.y + region.y)
            }
            LinkLayer(links: board.links, screenRects: rects, zoom: 1)
            ForEach(board.notes) { note in
                NoteView(note: note, style: board.resolvedStyle(for: note))
                    .offset(x: origin.x + note.x, y: origin.y + note.y)
            }
        }
    }
}

/// fileExporter 로 저장할 내보내기 파일 (PNG 또는 SVG).
struct ExportFile: FileDocument {
    static var readableContentTypes: [UTType] { [.png, .svg] }

    var data: Data
    var contentType: UTType

    init(data: Data, contentType: UTType) {
        self.data = data
        self.contentType = contentType
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
        contentType = configuration.contentType
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
