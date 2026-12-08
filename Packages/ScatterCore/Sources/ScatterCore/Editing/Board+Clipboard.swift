import Foundation

/// 복사/붙여넣기·복제에 쓰는 보드 조각.
/// 선택한 노트, 그 노트들끼리의 연결, 노트가 쓰는 스타일 프리셋을 담는다.
public struct BoardClip: Codable, Equatable, Sendable {
    /// 클립보드에 올릴 때 쓰는 타입 식별자
    public static let typeIdentifier = "com.tsk2.scatter.clip"

    public var notes: [Note]
    public var links: [Link]
    public var styles: [String: NoteStyle]

    public init(notes: [Note], links: [Link], styles: [String: NoteStyle] = [:]) {
        self.notes = notes
        self.links = links
        self.styles = styles
    }

    /// 다른 앱에 붙여넣을 때 쓰는 일반 텍스트 (노트 사이 빈 줄)
    public var plainText: String {
        notes.map(\.text).joined(separator: "\n\n")
    }

    public func jsonData() throws -> Data {
        try JSONEncoder().encode(self)
    }

    public init(jsonData: Data) throws {
        self = try JSONDecoder().decode(BoardClip.self, from: jsonData)
    }
}

extension Board {
    /// 선택한 노트들로 클립을 만든다. 선택이 비었으면 nil.
    public func clip(of ids: Set<String>) -> BoardClip? {
        let picked = notes.filter { ids.contains($0.id) }
        guard !picked.isEmpty else { return nil }
        let inner = links.filter { ids.contains($0.from) && ids.contains($0.to) }
        var usedStyles: [String: NoteStyle] = [:]
        for note in picked {
            if let key = note.style, let style = styles[key] { usedStyles[key] = style }
        }
        return BoardClip(notes: picked, links: inner, styles: usedStyles)
    }

    /// 클립을 `offset` 만큼 옮겨 붙여넣고, 새로 생긴 노트 ID들을 돌려준다.
    /// ID는 모두 새로 만들어 기존 노트와 겹치지 않는다. 같은 이름의 스타일이 이미 있으면 기존 것을 쓴다.
    @discardableResult
    public mutating func paste(_ clip: BoardClip, offset: Point) -> [String] {
        var idMap: [String: String] = [:]
        var newIDs: [String] = []
        for note in clip.notes {
            var copy = note
            copy.id = ScatterID.make()
            copy.x = (note.x + offset.x).rounded()
            copy.y = (note.y + offset.y).rounded()
            idMap[note.id] = copy.id
            notes.append(copy)
            newIDs.append(copy.id)
        }
        for link in clip.links {
            guard let from = idMap[link.from], let to = idMap[link.to] else { continue }
            var copy = link
            copy.id = ScatterID.make()
            copy.from = from
            copy.to = to
            links.append(copy)
        }
        for (key, style) in clip.styles where styles[key] == nil {
            styles[key] = style
        }
        return newIDs
    }

    /// 다른 앱에서 복사한 글자를 노트 하나로 붙여넣는다.
    @discardableResult
    public mutating func pasteText(_ text: String, at p: Point) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return addNote(at: p, text: trimmed)
    }

    /// 선택한 노트들끼리의 연결 모양을 한꺼번에 바꾼다. 바뀐 연결 수를 돌려준다.
    @discardableResult
    public mutating func setLinkStyle(among ids: Set<String>, kind: LinkKind? = nil, arrow: LinkArrow? = nil) -> Int {
        var changed = 0
        for i in links.indices where ids.contains(links[i].from) && ids.contains(links[i].to) {
            let before = links[i]
            if let kind { links[i].kind = kind }
            if let arrow { links[i].arrow = arrow }
            if links[i] != before { changed += 1 }
        }
        return changed
    }

    /// 선택한 노트들끼리의 연결 수
    public func linkCount(among ids: Set<String>) -> Int {
        links.count { ids.contains($0.from) && ids.contains($0.to) }
    }
}
