/// 연결선 모양.
public enum LinkKind: String, Codable, Sendable, CaseIterable {
    case dotted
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
public struct Link: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var from: String
    public var to: String
    public var kind: LinkKind
    public var arrow: LinkArrow
    public var label: String?

    public init(
        id: String = ScatterID.make(),
        from: String,
        to: String,
        kind: LinkKind = .dotted,
        arrow: LinkArrow = .none,
        label: String? = nil
    ) {
        self.id = id
        self.from = from
        self.to = to
        self.kind = kind
        self.arrow = arrow
        self.label = label
    }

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
