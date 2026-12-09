import ScatterCore
import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// 문서 목록(파일 앱·문서 선택 화면)에 보이는 미리보기 그림.
/// `.scatter` 는 글자(JSON) 파일이라 그냥 두면 시스템이 글자를 그대로 보여 준다 →
/// 보드를 그림으로 그려 파일의 썸네일 정보에 넣는다 (UIDocument 가 하는 것과 같은 방식).
@MainActor
enum DocumentThumbnail {
    static let maxSide: CGFloat = 1024

    static func write(board: Board, height: @escaping (String) -> Double, to url: URL) {
        // 그림은 화면 스레드에서 그리고, 파일에 붙이는 일은 뒤에서 한다.
        // 주의: 화면 스레드에서 파일 조정(NSFileCoordinator)을 하면 문서(DocumentGroup)도 화면 스레드에서
        // 같은 파일을 다루려다 서로 기다려 앱이 멈췄다.
        guard let image = render(board: board, height: height) else { return }
        let box = ImageBox(image: image)
        Task.detached(priority: .utility) {
            var error: NSError?
            NSFileCoordinator().coordinate(writingItemAt: url, options: .contentIndependentMetadataOnly, error: &error) { target in
                try? (target as NSURL).setResourceValue(
                    [URLThumbnailDictionaryItem.NSThumbnail1024x1024SizeKey: box.image],
                    forKey: .thumbnailDictionaryKey
                )
            }
        }
    }

    /// 다 그린 그림은 더 바뀌지 않으므로 다른 스레드로 넘겨도 안전
    private final class ImageBox: @unchecked Sendable {
        let image: PlatformImage
        init(image: PlatformImage) { self.image = image }
    }

    #if os(iOS)
    typealias PlatformImage = UIImage
    #else
    typealias PlatformImage = NSImage
    #endif

    static func render(board: Board, height: @escaping (String) -> Double) -> PlatformImage? {
        guard let bounds = board.contentBounds(height: height) else { return nil }
        let margin = 24.0
        let w = bounds.w + margin * 2, h = bounds.h + margin * 2
        let background = board.settings.background.flatMap { Color(hex: $0) } ?? .white
        let dark = board.settings.background.flatMap { Color.isLight(hex: $0) } == false
        let content = BoardSnapshot(board: board, height: height,
                                    origin: CGPoint(x: -bounds.x + margin, y: -bounds.y + margin))
            .frame(width: w, height: h)
            .background(background)
            .environment(\.colorScheme, dark ? .dark : .light)
        let renderer = ImageRenderer(content: content)
        // 긴 변이 1024px 가 되게 (작은 보드는 2배까지만 키움)
        renderer.scale = min(maxSide / max(w, h), 2)
        guard let cg = renderer.cgImage else { return nil }
        #if os(iOS)
        return UIImage(cgImage: cg)
        #else
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        #endif
    }
}
