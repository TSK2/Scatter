/// 캔버스 위의 노트 하나.
///
/// 위치는 왼쪽 위 기준, 단위는 줌 100%일 때의 포인트.
/// 높이는 텍스트와 너비로 렌더링 시 계산하므로 저장하지 않는다.
public struct Note: Codable, Equatable, Hashable, Identifiable, Sendable {
    public static let defaultWidth: Double = 160
    public static let minWidth: Double = 40

    public var id: String
    public var x: Double
    public var y: Double
    public var w: Double
    /// 경량 마크업 텍스트: `**굵게**`, `*기울임*`, `~~취소선~~`
    public var text: String
    /// `Board.styles` 의 키
    public var style: String?
    public var overrides: NoteStyleOverride?
    /// 이미지 노트면 `Board.assets` 의 키 (글자는 이미지 아래 설명으로 표시)
    public var image: String?

    public init(
        id: String = ScatterID.make(),
        x: Double,
        y: Double,
        w: Double = Note.defaultWidth,
        text: String = "",
        style: String? = nil,
        overrides: NoteStyleOverride? = nil,
        image: String? = nil
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.w = max(w, Note.minWidth)
        self.text = text
        self.style = style
        self.overrides = overrides
        self.image = image
    }
}
