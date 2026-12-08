import ScatterCore
import UniformTypeIdentifiers

#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// 시스템 클립보드. Scatter 노트(JSON)와 일반 텍스트를 함께 올려서
/// 같은 앱끼리는 노트·연결·스타일 그대로, 다른 앱에는 글자로 붙여넣어지게 한다.
@MainActor
enum Clipboard {
    static func write(_ clip: BoardClip) {
        guard let data = try? clip.jsonData() else { return }
        #if os(macOS)
        let pb = NSPasteboard.general
        pb.clearContents()
        let item = NSPasteboardItem()
        item.setData(data, forType: NSPasteboard.PasteboardType(BoardClip.typeIdentifier))
        item.setString(clip.plainText, forType: .string)
        pb.writeObjects([item])
        #else
        UIPasteboard.general.setItems([[
            BoardClip.typeIdentifier: data,
            UTType.utf8PlainText.identifier: clip.plainText,
        ]])
        #endif
    }

    /// 클립보드 내용: Scatter 노트가 있으면 clip, 없으면 일반 텍스트.
    static func read() -> (clip: BoardClip?, text: String?) {
        #if os(macOS)
        let pb = NSPasteboard.general
        let data = pb.data(forType: NSPasteboard.PasteboardType(BoardClip.typeIdentifier))
        let text = pb.string(forType: .string)
        #else
        let pb = UIPasteboard.general
        let data = pb.data(forPasteboardType: BoardClip.typeIdentifier)
        let text = pb.hasStrings ? pb.string : nil
        #endif
        if let data, let clip = try? BoardClip(jsonData: data) {
            return (clip, nil)
        }
        return (nil, text)
    }
}

/// 글자 편집 중일 때는 복사·붙여넣기 등을 노트가 아니라 글자 입력 칸으로 넘긴다.
@MainActor
enum StandardEdit {
    enum Action { case cut, copy, paste, selectAll }

    static func send(_ action: Action) {
        #if os(macOS)
        let selector: Selector = switch action {
        case .cut: #selector(NSText.cut(_:))
        case .copy: #selector(NSText.copy(_:))
        case .paste: #selector(NSText.paste(_:))
        case .selectAll: #selector(NSResponder.selectAll(_:))
        }
        NSApp.sendAction(selector, to: nil, from: nil)
        #else
        let selector: Selector = switch action {
        case .cut: #selector(UIResponderStandardEditActions.cut(_:))
        case .copy: #selector(UIResponderStandardEditActions.copy(_:))
        case .paste: #selector(UIResponderStandardEditActions.paste(_:))
        case .selectAll: #selector(UIResponderStandardEditActions.selectAll(_:))
        }
        UIApplication.shared.sendAction(selector, to: nil, from: nil, for: nil)
        #endif
    }
}
