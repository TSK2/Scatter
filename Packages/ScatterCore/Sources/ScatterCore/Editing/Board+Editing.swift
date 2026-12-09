import Foundation

/// 보드 편집 연산. UI는 이 함수들로만 보드를 바꾼다 (실행 취소는 UI 쪽에서 스냅샷으로 처리).
/// 좌표는 저장 파일이 깔끔하도록 정수로 반올림한다.
extension Board {
    public enum LinkToggleResult: Equatable, Sendable {
        case added(String)
        case removed
        case unchanged
    }

    // MARK: - 노트

    /// `p` 를 노트의 왼쪽 위로 하는 새 노트를 만들고 ID를 돌려준다.
    @discardableResult
    public mutating func addNote(
        at p: Point,
        text: String = "",
        width: Double = Note.defaultWidth,
        id: String = ScatterID.make()
    ) -> String {
        notes.append(Note(id: id, x: p.x.rounded(), y: p.y.rounded(), w: width, text: text))
        return id
    }

    /// 이미지 노트를 만든다. 너비는 이미지 비율을 유지하며 `width` 로 맞춘다.
    @discardableResult
    public mutating func addImageNote(
        at p: Point,
        asset: ImageAsset,
        width: Double = 240,
        id: String = ScatterID.make()
    ) -> String {
        let key = ScatterID.make()
        assets[key] = asset
        let w = min(width, Double(asset.width))
        notes.append(Note(id: id, x: p.x.rounded(), y: p.y.rounded(), w: max(w.rounded(), Note.minWidth), image: key))
        return id
    }

    /// 어떤 노트도 쓰지 않는 이미지를 지우고, 지운 개수를 돌려준다.
    @discardableResult
    public mutating func pruneAssets() -> Int {
        let used = Set(notes.compactMap(\.image))
        let unused = assets.keys.filter { !used.contains($0) }
        for key in unused { assets[key] = nil }
        return unused.count
    }

    public mutating func setText(_ text: String, of id: String) {
        guard let i = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[i].text = text
    }

    public mutating func setWidth(_ width: Double, of id: String) {
        guard let i = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[i].w = max(width.rounded(), Note.minWidth)
    }

    public mutating func moveNotes(_ ids: Set<String>, by delta: Point) {
        guard !ids.isEmpty, delta != Point(0, 0) else { return }
        for i in notes.indices where ids.contains(notes[i].id) {
            notes[i].x = (notes[i].x + delta.x).rounded()
            notes[i].y = (notes[i].y + delta.y).rounded()
        }
    }

    /// 노트를 지우고, 그 노트에 붙은 연결도 함께 지운다.
    public mutating func deleteNotes(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        notes.removeAll { ids.contains($0.id) }
        links.removeAll { ids.contains($0.from) || ids.contains($0.to) }
    }

    // MARK: - 연결

    public func link(between a: String, and b: String) -> Link? {
        let key = Link.EndpointKey(a, b)
        return links.first { $0.endpointKey == key }
    }

    /// Scapple 방식: 이미 연결돼 있으면 끊고, 없으면 잇는다.
    @discardableResult
    public mutating func toggleLink(
        between a: String,
        and b: String,
        kind: LinkKind = .dotted,
        arrow: LinkArrow = .none
    ) -> LinkToggleResult {
        guard a != b, note(id: a) != nil, note(id: b) != nil else { return .unchanged }
        let key = Link.EndpointKey(a, b)
        if let i = links.firstIndex(where: { $0.endpointKey == key }) {
            links.remove(at: i)
            return .removed
        }
        let link = Link(from: a, to: b, kind: kind, arrow: arrow)
        links.append(link)
        return .added(link.id)
    }

    // MARK: - 조회

    /// 노트 사각형. 높이는 렌더링해야 알 수 있으므로 호출하는 쪽에서 넘겨준다.
    public func rect(of note: Note, height: Double) -> Rect {
        Rect(x: note.x, y: note.y, w: note.w, h: height)
    }

    /// `p` 위치에 있는 가장 위(나중에 그려진) 노트.
    public func noteID(
        at p: Point,
        excluding excluded: Set<String> = [],
        height: (String) -> Double
    ) -> String? {
        notes.last { !excluded.contains($0.id) && rect(of: $0, height: height($0.id)).contains(p) }?.id
    }

    /// `area` 와 겹치는 노트들 (사각형 선택용).
    public func noteIDs(intersecting area: Rect, height: (String) -> Double) -> Set<String> {
        Set(notes.filter { rect(of: $0, height: height($0.id)).intersects(area) }.map(\.id))
    }

    /// 모든 노트와 영역을 감싸는 사각형. 비어 있으면 nil.
    public func contentBounds(height: (String) -> Double) -> Rect? {
        let rects = notes.map { rect(of: $0, height: height($0.id)) }
            + regions.map { Rect(x: $0.x, y: $0.y, w: $0.w, h: $0.h) }
        return rects.dropFirst().reduce(rects.first) { acc, r in acc?.union(r) }
    }

    /// 수정 시각 갱신.
    public mutating func touch(_ now: Date = Date()) {
        meta.updatedAt = now
    }
}
