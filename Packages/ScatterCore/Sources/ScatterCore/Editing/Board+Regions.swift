import Foundation

/// 배경 영역(Region) 편집.
extension Board {
    public static let regionPadding: Double = 20
    /// 제목이 들어갈 위쪽 여백
    public static let regionTitleSpace: Double = 22

    public func region(id: String) -> Region? {
        regions.first { $0.id == id }
    }

    /// 선택한 노트들을 감싸는 배경 영역을 만들고 ID를 돌려준다.
    @discardableResult
    public mutating func addRegion(
        around ids: Set<String>,
        title: String? = nil,
        color: String = "#E8F0FE",
        height: (String) -> Double
    ) -> String? {
        let rects = notes.filter { ids.contains($0.id) }.map { rect(of: $0, height: height($0.id)) }
        guard let first = rects.first else { return nil }
        let bounds = rects.dropFirst().reduce(first) { $0.union($1) }
        let p = Board.regionPadding
        let top = p + (title == nil ? 0 : Board.regionTitleSpace)
        let region = Region(
            x: (bounds.x - p).rounded(),
            y: (bounds.y - top).rounded(),
            w: (bounds.w + p * 2).rounded(),
            h: (bounds.h + p + top).rounded(),
            color: color,
            title: title
        )
        // 영역은 노트 뒤에 그려지므로, 큰 영역이 작은 영역을 가리지 않도록 앞쪽에 넣는다
        regions.insert(region, at: 0)
        return region.id
    }

    /// 영역 안에 (중심이) 들어 있는 노트들 — 영역을 옮길 때 같이 옮긴다.
    public func noteIDs(inRegion id: String, height: (String) -> Double) -> Set<String> {
        guard let r = region(id: id) else { return [] }
        let area = Rect(x: r.x, y: r.y, w: r.w, h: r.h)
        return Set(notes.filter { area.contains(rect(of: $0, height: height($0.id)).center) }.map(\.id))
    }

    /// 영역과 그 안의 노트들을 함께 옮긴다.
    public mutating func moveRegion(_ id: String, by delta: Point, carrying noteIDs: Set<String>) {
        guard let i = regions.firstIndex(where: { $0.id == id }) else { return }
        regions[i].x = (regions[i].x + delta.x).rounded()
        regions[i].y = (regions[i].y + delta.y).rounded()
        moveNotes(noteIDs, by: delta)
    }

    public mutating func setRegionFrame(_ id: String, to frame: Rect) {
        guard let i = regions.firstIndex(where: { $0.id == id }) else { return }
        regions[i].x = frame.x.rounded()
        regions[i].y = frame.y.rounded()
        regions[i].w = max(frame.w.rounded(), 40)
        regions[i].h = max(frame.h.rounded(), 40)
    }

    public mutating func updateRegion(_ id: String, title: String?? = nil, color: String? = nil) {
        guard let i = regions.firstIndex(where: { $0.id == id }) else { return }
        if let title {
            let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines)
            regions[i].title = (trimmed?.isEmpty ?? true) ? nil : trimmed
        }
        if let color { regions[i].color = color }
    }

    public mutating func deleteRegions(_ ids: Set<String>) {
        regions.removeAll { ids.contains($0.id) }
    }

    /// `p` 위치의 영역 (위에 그려진 것 = 배열 뒤쪽 우선).
    public func regionID(at p: Point) -> String? {
        regions.last { Rect(x: $0.x, y: $0.y, w: $0.w, h: $0.h).contains(p) }?.id
    }
}
