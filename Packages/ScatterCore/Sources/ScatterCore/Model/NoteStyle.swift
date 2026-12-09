/// 노트 테두리 모양.
public enum NoteBorder: String, Codable, Sendable, CaseIterable {
    /// 글자만 (Scapple 기본)
    case none
    case square
    case rounded
    case ellipse
    /// 뭉게뭉게 구름
    case cloud
    /// 그림자가 있는 메모지
    case sticky
    /// 파선 상자
    case dashed
}

/// 노트 글자 정렬.
public enum TextAlign: String, Codable, Sendable, CaseIterable {
    case leading, center, trailing
}

/// 노트 스타일. 색상은 `#RRGGBB` 또는 `#RRGGBBAA` 문자열로 저장한다.
/// 빈 문자열은 "시스템 기본 색" (라이트/다크 모드를 따라감).
///
/// `align`, `borderWidth` 는 나중에 추가된 항목이라 파일에 없으면 기본값으로 읽는다.
public struct NoteStyle: Codable, Equatable, Hashable, Sendable {
    public var fill: String
    public var stroke: String
    public var textColor: String
    public var border: NoteBorder
    public var fontSize: Double
    public var align: TextAlign
    public var borderWidth: Double

    public init(
        fill: String = "#00000000",
        stroke: String = "#00000000",
        textColor: String = "",
        border: NoteBorder = .none,
        fontSize: Double = 14,
        align: TextAlign = .leading,
        borderWidth: Double = 1
    ) {
        self.fill = fill
        self.stroke = stroke
        self.textColor = textColor
        self.border = border
        self.fontSize = fontSize
        self.align = align
        self.borderWidth = borderWidth
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fill = try c.decode(String.self, forKey: .fill)
        stroke = try c.decode(String.self, forKey: .stroke)
        textColor = try c.decode(String.self, forKey: .textColor)
        border = try c.decode(NoteBorder.self, forKey: .border)
        fontSize = try c.decode(Double.self, forKey: .fontSize)
        align = try c.decodeIfPresent(TextAlign.self, forKey: .align) ?? .leading
        borderWidth = try c.decodeIfPresent(Double.self, forKey: .borderWidth) ?? 1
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
    public var align: TextAlign?
    public var borderWidth: Double?

    public init(
        fill: String? = nil,
        stroke: String? = nil,
        textColor: String? = nil,
        border: NoteBorder? = nil,
        fontSize: Double? = nil,
        align: TextAlign? = nil,
        borderWidth: Double? = nil
    ) {
        self.fill = fill
        self.stroke = stroke
        self.textColor = textColor
        self.border = border
        self.fontSize = fontSize
        self.align = align
        self.borderWidth = borderWidth
    }

    public var isEmpty: Bool {
        fill == nil && stroke == nil && textColor == nil && border == nil && fontSize == nil
            && align == nil && borderWidth == nil
    }

    public func applied(to base: NoteStyle) -> NoteStyle {
        NoteStyle(
            fill: fill ?? base.fill,
            stroke: stroke ?? base.stroke,
            textColor: textColor ?? base.textColor,
            border: border ?? base.border,
            fontSize: fontSize ?? base.fontSize,
            align: align ?? base.align,
            borderWidth: borderWidth ?? base.borderWidth
        )
    }

    /// `change` 에서 지정한 항목만 덮어쓴 결과
    public func merged(with change: NoteStyleOverride) -> NoteStyleOverride {
        NoteStyleOverride(
            fill: change.fill ?? fill,
            stroke: change.stroke ?? stroke,
            textColor: change.textColor ?? textColor,
            border: change.border ?? border,
            fontSize: change.fontSize ?? fontSize,
            align: change.align ?? align,
            borderWidth: change.borderWidth ?? borderWidth
        )
    }
}

/// 한 번에 고르는 빠른 스타일 (스타일 패널의 "빠른 스타일").
public enum QuickStyle: String, CaseIterable, Sendable {
    case plain, title, highlight, question, memo, todo

    public var style: NoteStyle {
        switch self {
        case .plain:
            NoteStyle()
        case .title:
            NoteStyle(fontSize: 22, align: .center)
        case .highlight:
            NoteStyle(fill: "#FFF6D5", stroke: "#D4A72C", border: .rounded, fontSize: 15, borderWidth: 2)
        case .question:
            NoteStyle(fill: "#E3F2FD", stroke: "#1565C0", textColor: "#1565C0", border: .cloud, align: .center,
                      borderWidth: 1.5)
        case .memo:
            NoteStyle(fill: "#FFF59D", textColor: "#3E2723", border: .sticky)
        case .todo:
            NoteStyle(stroke: "#8A8A8E", border: .dashed, borderWidth: 1.5)
        }
    }

    /// 노트에 덧씌울 개별 스타일 (모든 항목을 지정)
    public var override: NoteStyleOverride {
        let s = style
        return NoteStyleOverride(fill: s.fill, stroke: s.stroke, textColor: s.textColor, border: s.border,
                                 fontSize: s.fontSize, align: s.align, borderWidth: s.borderWidth)
    }
}
