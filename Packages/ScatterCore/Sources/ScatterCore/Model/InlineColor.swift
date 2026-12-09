import Foundation

/// 노트 글자 일부에 색을 입히는 표시: `{#C62828}빨간 글자{/}`.
/// 굵게(`**`)·기울임(`*`)처럼 글자 안에 그대로 저장되어 다른 앱에서도 읽을 수 있다.
public enum InlineColor {
    /// 색이 같은 한 덩어리
    public struct Run: Equatable, Sendable {
        public var text: String
        /// `#RRGGBB`, 색 없음이면 nil
        public var color: String?
    }

    static let pattern = try! NSRegularExpression(pattern: #"\{(#[0-9A-Fa-f]{6})\}(.*?)\{/\}"#, options: [.dotMatchesLineSeparators])

    public static func open(_ hex: String) -> String { "{\(hex)}" }
    public static let close = "{/}"

    /// 글자를 색 덩어리로 나눈다. 닫히지 않은 표시는 글자 그대로 둔다.
    public static func runs(_ text: String) -> [Run] {
        let ns = text as NSString
        var out: [Run] = []
        var last = 0
        for m in pattern.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            if m.range.location > last {
                out.append(Run(text: ns.substring(with: NSRange(location: last, length: m.range.location - last)), color: nil))
            }
            let inner = ns.substring(with: m.range(at: 2))
            if !inner.isEmpty { out.append(Run(text: inner, color: ns.substring(with: m.range(at: 1)).uppercased())) }
            last = m.range.location + m.range.length
        }
        if last < ns.length { out.append(Run(text: ns.substring(from: last), color: nil)) }
        return out
    }

    /// 색 표시만 지운 글자
    public static func strip(_ text: String) -> String {
        runs(text).map(\.text).joined()
    }
}
