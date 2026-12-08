import SwiftUI

#if os(macOS)
import AppKit

/// macOS 트랙패드 두 손가락 스크롤 / 마우스 휠을 받는다.
/// SwiftUI(macOS 14)에는 스크롤 휠 제스처가 없어서, 배경에 보이지 않는 NSView 를 깔고
/// 같은 창·같은 영역에서 일어난 스크롤 이벤트만 넘겨준다. 마우스 클릭은 막지 않는다.
struct ScrollWheelCatcher: NSViewRepresentable {
    /// (dx, dy, ⌘ 눌림 여부, 마우스 위치 — 뷰 좌표, 왼쪽 위 원점)
    var onScroll: (CGFloat, CGFloat, Bool, CGPoint) -> Void

    func makeNSView(context: Context) -> CatcherView {
        let view = CatcherView()
        view.onScroll = onScroll
        return view
    }

    func updateNSView(_ view: CatcherView, context: Context) {
        view.onScroll = onScroll
    }

    final class CatcherView: NSView {
        var onScroll: ((CGFloat, CGFloat, Bool, CGPoint) -> Void)?
        private var monitor: Any?

        override var isFlipped: Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { nil } // 클릭은 통과

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, event.window === self.window else { return event }
                let p = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(p) else { return event }
                let scale: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 10
                self.onScroll?(
                    event.scrollingDeltaX * scale,
                    event.scrollingDeltaY * scale,
                    event.modifierFlags.contains(.command),
                    p
                )
                return nil
            }
        }
        // 창에서 떨어질 때(window == nil) 위에서 모니터를 해제하므로 deinit 은 필요 없다.
    }
}
#endif
