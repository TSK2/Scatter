/// 연결선 모양.
public enum LinkKind: String, Codable, Sendable, CaseIterable {
    case dotted
    case dashed
    case solid
}

/// 화살표 방향. `forward` 는 from → to.
public enum LinkArrow: String, Codable, Sendable, CaseIterable {
    case none
    case forward
    case backward
    case both
}

/// 두 노트 사이의 연결.
///
/// `color`, `width`, `curved` 는 나중에 추가된 선택 항목 (없으면 회색·1.5·직선).
public struct Link: Codable, Equatable, Hashable, Identifiable, Sendable {
    public static let defaultWidth: Double = 1.5

    public var id: String
    public var from: String
    public var to: String
    public var kind: LinkKind
    public var arrow: LinkArrow
    public var label: String?
    /// `#RRGGBB(AA)`. nil 이면 기본 회색
    public var color: String?
    /// 선 굵기 (pt). nil 이면 1.5
    public var width: Double?
    /// 곡선으로 그릴지. nil 이면 직선
    public var curved: Bool?

    public init(
        id: String = ScatterID.make(),
        from: String,
        to: String,
        kind: LinkKind = .dotted,
        arrow: LinkArrow = .none,
        label: String? = nil,
        color: String? = nil,
        width: Double? = nil,
        curved: Bool? = nil
    ) {
        self.id = id
        self.from = from
        self.to = to
        self.kind = kind
        self.arrow = arrow
        self.label = label
        self.color = color
        self.width = width
        self.curved = curved
    }

    public var lineWidth: Double { width ?? Link.defaultWidth }
    public var isCurved: Bool { curved ?? false }

    /// 방향과 상관없이 같은 두 노트를 잇는지 비교하기 위한 키.
    public var endpointKey: EndpointKey { EndpointKey(from, to) }

    public struct EndpointKey: Hashable, Sendable {
        public let a: String
        public let b: String

        public init(_ x: String, _ y: String) {
            if x <= y { a = x; b = y } else { a = y; b = x }
        }
    }
}
