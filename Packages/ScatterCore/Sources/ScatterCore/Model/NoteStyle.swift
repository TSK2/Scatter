/// 노트 테두리 모양.
public enum NoteBorder: String, Codable, Sendable, CaseIterable {
    case none
    case square
    case rounded
    case cloud
}

/// 노트 스타일. 색상은 `#RRGGBB` 또는 `#RRGGBBAA` 문자열로 저장한다.
/// 빈 문자열은 "시스템 기본 색" (라이트/다크 모드를 따라감).
public struct NoteStyle: Codable, Equatable, Hashable, Sendable {
    public var fill: String
    public var stroke: String
    public var textColor: String
    public var border: NoteBorder
    public var fontSize: Double

    public init(
        fill: String = "#00000000",
        stroke: String = "#00000000",
        textColor: String = "",
        border: NoteBorder = .none,
        fontSize: Double = 14
    ) {
        self.fill = fill
        self.stroke = stroke
        self.textColor = textColor
        self.border = border
        self.fontSize = fontSize
    }

    /// Scapple처럼 테두리 없이 글자만 보이는 기본 스타일.
    public static let plain = NoteStyle()
}

/// 노트 하나에만 적용하는 개별 스타일. 지정한 항목만 프리셋을 덮어쓴다.
public struct NoteStyleOverride: Codable, Equatable, Hashable, Sendable {
    public var fill: String?
    public var stroke: String?
    public var textColor: String?
    public var border: NoteBorder?
    public var fontSize: Double?

    public init(
        fill: String? = nil,
        stroke: String? = nil,
        textColor: String? = nil,
        border: NoteBorder? = nil,
        fontSize: Double? = nil
    ) {
        self.fill = fill
        self.stroke = stroke
        self.textColor = textColor
        self.border = border
        self.fontSize = fontSize
    }

    public var isEmpty: Bool {
        fill == nil && stroke == nil && textColor == nil && border == nil && fontSize == nil
    }

    public func applied(to base: NoteStyle) -> NoteStyle {
        NoteStyle(
            fill: fill ?? base.fill,
            stroke: stroke ?? base.stroke,
            textColor: textColor ?? base.textColor,
            border: border ?? base.border,
            fontSize: fontSize ?? base.fontSize
        )
    }
}
