import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

extension Color {
    /// `#RRGGBB` / `#RRGGBBAA` → Color. 빈 문자열이나 잘못된 값은 nil (= 시스템 기본 색 사용).
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        guard s.hasPrefix("#") else { return nil }
        s.removeFirst()
        guard s.count == 6 || s.count == 8, let v = UInt64(s, radix: 16) else { return nil }
        let hasAlpha = s.count == 8
        let r = Double((v >> (hasAlpha ? 24 : 16)) & 0xFF) / 255
        let g = Double((v >> (hasAlpha ? 16 : 8)) & 0xFF) / 255
        let b = Double((v >> (hasAlpha ? 8 : 0)) & 0xFF) / 255
        let a = hasAlpha ? Double(v & 0xFF) / 255 : 1
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// 배경색이 밝으면 true (알파가 낮은 투명색은 nil). 글자색을 기본으로 둔 노트의 대비를 맞출 때 쓴다.
    static func isLight(hex: String) -> Bool? {
        var s = hex.trimmingCharacters(in: .whitespaces)
        guard s.hasPrefix("#") else { return nil }
        s.removeFirst()
        guard s.count == 6 || s.count == 8, let v = UInt64(s, radix: 16) else { return nil }
        let hasAlpha = s.count == 8
        if hasAlpha, (v & 0xFF) < 0x80 { return nil }
        let r = Double((v >> (hasAlpha ? 24 : 16)) & 0xFF) / 255
        let g = Double((v >> (hasAlpha ? 16 : 8)) & 0xFF) / 255
        let b = Double((v >> (hasAlpha ? 8 : 0)) & 0xFF) / 255
        return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.6
    }

    /// 노트 글자색: 지정했으면 그 색, 기본이면 배경 밝기에 맞춰 (다크 모드에서 밝은 노트에 흰 글자 방지)
    static func noteText(_ textHex: String, fill fillHex: String) -> Color {
        if let c = Color(hex: textHex) { return c }
        switch isLight(hex: fillHex) {
        case true?: return Color(.sRGB, white: 0.1, opacity: 1)
        case false?: return Color(.sRGB, white: 0.95, opacity: 1)
        case nil: return .primary
        }
    }

    /// 색 → `#RRGGBB` (직접 고른 색을 파일에 저장할 때)
    var hexString: String? {
        #if os(iOS)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else { return nil }
        #else
        guard let c = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        let r = c.redComponent, g = c.greenComponent, b = c.blueComponent
        #endif
        func v(_ x: CGFloat) -> Int { Int((min(max(x, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", v(r), v(g), v(b))
    }
}
