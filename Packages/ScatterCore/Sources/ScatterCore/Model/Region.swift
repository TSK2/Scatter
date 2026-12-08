/// 노트 묶음 뒤에 깔리는 배경 영역 (Scapple의 Background Shape).
public struct Region: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var x: Double
    public var y: Double
    public var w: Double
    public var h: Double
    public var color: String
    public var title: String?

    public init(
        id: String = ScatterID.make(),
        x: Double,
        y: Double,
        w: Double,
        h: Double,
        color: String = "#E8F0FE",
        title: String? = nil
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.w = w
        self.h = h
        self.color = color
        self.title = title
    }
}
