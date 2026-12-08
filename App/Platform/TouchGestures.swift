#if os(iOS)
import SwiftUI
import UIKit

/// iPad 전용 입력: SwiftUI 제스처로는 구분할 수 없는 것들을 UIKit 인식기로 받는다. (iOS 18+)
/// - 빈 곳 길게 누르기(손가락) → 새 노트
/// - Apple Pencil 드래그 → 사각형 선택 (손가락 드래그는 그대로 화면 이동)
/// - 트랙패드·마우스 두 손가락 스크롤 → 화면 이동
struct TouchExtras: ViewModifier {
    var onLongPress: (CGPoint) -> Void
    var onPencil: (UIGestureRecognizer.State, CGPoint) -> Void
    var onScroll: (CGSize) -> Void

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            // UIKit 인식기는 .gesture 로 붙인다. 위임자(SimultaneousDelegate)가
            // SwiftUI 의 탭·드래그·핀치와 동시에 인식되도록 허용한다.
            content
                .gesture(LongPressRecognizer(action: onLongPress))
                .gesture(PencilPanRecognizer(action: onPencil))
                .gesture(ScrollPanRecognizer(action: onScroll))
        } else {
            content
        }
    }
}

@available(iOS 18.0, *)
private struct LongPressRecognizer: UIGestureRecognizerRepresentable {
    var action: (CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> SimultaneousDelegate { SimultaneousDelegate() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let r = UILongPressGestureRecognizer()
        r.delegate = context.coordinator
        r.minimumPressDuration = 0.45
        r.allowableMovement = 10
        r.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
        return r
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        guard recognizer.state == .began else { return }
        action(context.converter.location(in: .named(BoardView.space)))
    }
}

@available(iOS 18.0, *)
private struct PencilPanRecognizer: UIGestureRecognizerRepresentable {
    var action: (UIGestureRecognizer.State, CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> SimultaneousDelegate { SimultaneousDelegate() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let r = UIPanGestureRecognizer()
        r.delegate = context.coordinator
        r.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
        r.maximumNumberOfTouches = 1
        return r
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        action(recognizer.state, context.converter.location(in: .named(BoardView.space)))
    }
}

@available(iOS 18.0, *)
private struct ScrollPanRecognizer: UIGestureRecognizerRepresentable {
    var action: (CGSize) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> SimultaneousDelegate { SimultaneousDelegate() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let r = UIPanGestureRecognizer()
        r.delegate = context.coordinator
        r.allowedScrollTypesMask = .all // 트랙패드·마우스 휠
        r.allowedTouchTypes = [] // 손가락·펜 터치는 받지 않음
        return r
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let t = recognizer.translation(in: recognizer.view)
        recognizer.setTranslation(.zero, in: recognizer.view)
        action(CGSize(width: t.x, height: t.y))
    }
}

/// 다른 제스처(SwiftUI 탭·드래그·핀치)와 동시에 인식되도록 허용
final class SimultaneousDelegate: NSObject, UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

/// 가벼운 햅틱 (노트 생성 등)
@MainActor
enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
#endif
