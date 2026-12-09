import Foundation

/// 연결을 따라 보드를 개요(트리)로 바꿔 Markdown / OPML 로 내보낸다. 플랫폼 독립.
///
/// 규칙
/// - 연결로 이어진 묶음마다 하나의 트리. 묶음의 뿌리는 프리셋 스타일이 있는 노트 중 맨 위, 없으면 맨 위(같으면 왼쪽) 노트
/// - 뿌리에서 가까운 순서(너비 우선)로 자식이 정해지고, 형제는 위→아래, 왼→오 순서
/// - 연결 없는 노트는 각자 하나의 항목
/// - 묶음끼리는 뿌리의 위치 순서
public struct OutlineNode: Equatable, Sendable {
    public var text: String
    public var children: [OutlineNode]

    public init(text: String, children: [OutlineNode] = []) {
        self.text = text
        self.children = children
    }
}

public enum OutlineExport {
    /// 내보내기 설정
    public struct Options: Equatable, Sendable {
        /// 맨 위 제목. nil 이면 보드 제목
        public var title: String?
        /// 배경 영역마다 장(Markdown `##`, OPML 한 단계)으로 나눌지
        public var regionsAsSections: Bool
        /// 글자 없는 이미지 노트를 "[이미지]" 항목으로 넣을지 (빼면 그 아래 항목이 한 단계 올라온다)
        public var includeImages: Bool

        public init(title: String? = nil, regionsAsSections: Bool = true, includeImages: Bool = true) {
            self.title = title
            self.regionsAsSections = regionsAsSections
            self.includeImages = includeImages
        }
    }

    /// 장(배경 영역) 하나. 제목이 nil 이면 영역 밖 노트들
    public struct Section: Equatable, Sendable {
        public var title: String?
        public var nodes: [OutlineNode]
    }

    public static func tree(_ board: Board) -> [OutlineNode] {
        rootedTrees(board, includeImages: true).map(\.node)
    }

    /// 배경 영역별로 묶은 개요. 영역은 위→아래, 왼→오 순서이고, 트리의 뿌리 노트(왼쪽 위 점)가 들어 있는 영역에 속한다.
    /// 영역이 없거나 `regionsAsSections` 가 꺼져 있으면 제목 없는 장 하나.
    public static func sections(_ board: Board, options: Options = Options()) -> [Section] {
        let trees = rootedTrees(board, includeImages: options.includeImages)
        guard options.regionsAsSections, !board.regions.isEmpty else {
            return [Section(title: nil, nodes: trees.map(\.node))]
        }
        let byID = Dictionary(board.notes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let regions = board.regions.sorted { ($0.y, $0.x, $0.id) < ($1.y, $1.x, $1.id) }
        var buckets = Array(repeating: [OutlineNode](), count: regions.count)
        var outside: [OutlineNode] = []
        for (root, node) in trees {
            let note = byID[root]
            let p = Point(note?.x ?? 0, note?.y ?? 0)
            // 겹친 영역이면 더 작은(안쪽) 영역
            let hit = regions.indices
                .filter { Rect(x: regions[$0].x, y: regions[$0].y, w: regions[$0].w, h: regions[$0].h).contains(p) }
                .min { regions[$0].w * regions[$0].h < regions[$1].w * regions[$1].h }
            if let hit { buckets[hit].append(node) } else { outside.append(node) }
        }
        var result: [Section] = []
        for (i, region) in regions.enumerated() where !buckets[i].isEmpty {
            let title = region.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            result.append(Section(title: (title?.isEmpty ?? true) ? "영역 \(i + 1)" : title, nodes: buckets[i]))
        }
        if !outside.isEmpty { result.append(Section(title: nil, nodes: outside)) }
        return result
    }

    static func rootedTrees(_ board: Board, includeImages: Bool) -> [(root: String, node: OutlineNode)] {
        let byID = Dictionary(board.notes.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var adjacency: [String: [String]] = [:]
        for link in board.links where byID[link.from] != nil && byID[link.to] != nil {
            adjacency[link.from, default: []].append(link.to)
            adjacency[link.to, default: []].append(link.from)
        }
        let order: (String, String) -> Bool = { a, b in
            let na = byID[a]!, nb = byID[b]!
            return (na.y, na.x, na.id) < (nb.y, nb.x, nb.id)
        }

        // 연결 묶음 찾기
        var visited = Set<String>()
        var components: [[String]] = []
        for note in board.notes.sorted(by: { order($0.id, $1.id) }) where !visited.contains(note.id) {
            var stack = [note.id], comp: [String] = []
            visited.insert(note.id)
            while let id = stack.popLast() {
                comp.append(id)
                for next in adjacency[id, default: []] where visited.insert(next).inserted {
                    stack.append(next)
                }
            }
            components.append(comp)
        }

        var roots: [(root: String, node: OutlineNode)] = []
        for comp in components {
            let sorted = comp.sorted(by: order)
            let root = sorted.first { byID[$0]?.style != nil } ?? sorted[0]

            // 너비 우선으로 부모 정하기
            var parent: [String: String] = [:]
            var seen: Set<String> = [root]
            var queue = [root]
            var head = 0
            while head < queue.count {
                let id = queue[head]; head += 1
                for next in adjacency[id, default: []].sorted(by: order) where seen.insert(next).inserted {
                    parent[next] = id
                    queue.append(next)
                }
            }
            var children: [String: [String]] = [:]
            for (child, p) in parent { children[p, default: []].append(child) }

            /// 글자 없는 이미지 노트를 뺄 때는 그 자식들이 그 자리로 올라온다 → 노드 목록을 돌려준다
            func build(_ id: String) -> [OutlineNode] {
                let note = byID[id]!
                let kids = children[id, default: []].sorted(by: order).flatMap(build)
                let imageOnly = note.image != nil && note.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                if imageOnly && !includeImages { return kids }
                return [OutlineNode(text: imageOnly ? "[이미지]" : note.text, children: kids)]
            }
            for node in build(root) { roots.append((root, node)) }
        }
        return roots.sorted { order($0.root, $1.root) }
    }

    // MARK: - Markdown

    public static func markdown(_ board: Board, options: Options = Options()) -> String {
        var out = "# \(options.title ?? board.meta.title)\n\n"
        func write(_ node: OutlineNode, depth: Int) {
            let indent = String(repeating: "  ", count: depth)
            out += "\(indent)- \(oneLine(node.text))\n"
            for child in node.children { write(child, depth: depth + 1) }
        }
        let parts = sections(board, options: options)
        for (i, section) in parts.enumerated() {
            if let title = section.title {
                out += "## \(oneLine(title))\n\n"
            } else if parts.count > 1 {
                out += "## 기타\n\n"
            }
            for root in section.nodes { write(root, depth: 0) }
            if i < parts.count - 1 { out += "\n" }
        }
        return out
    }

    // MARK: - OPML

    public static func opml(_ board: Board, options: Options = Options()) -> String {
        var out = """
        <?xml version="1.0" encoding="UTF-8"?>
        <opml version="2.0">
        <head><title>\(SVGExport.escape(options.title ?? board.meta.title))</title></head>
        <body>

        """
        func write(_ node: OutlineNode, depth: Int) {
            let indent = String(repeating: "  ", count: depth + 1)
            let text = SVGExport.escape(oneLine(Board.plainText(node.text)))
            if node.children.isEmpty {
                out += "\(indent)<outline text=\"\(text)\"/>\n"
            } else {
                out += "\(indent)<outline text=\"\(text)\">\n"
                for child in node.children { write(child, depth: depth + 1) }
                out += "\(indent)</outline>\n"
            }
        }
        let parts = sections(board, options: options)
        for section in parts {
            if section.title != nil || parts.count > 1 {
                // 장 = 한 단계 위 항목
                write(OutlineNode(text: section.title ?? "기타", children: section.nodes), depth: 0)
            } else {
                for root in section.nodes { write(root, depth: 0) }
            }
        }
        out += "</body>\n</opml>\n"
        return out
    }

    /// 여러 줄 노트는 한 줄로 (줄바꿈 → 공백)
    static func oneLine(_ text: String) -> String {
        InlineColor.strip(text).split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " ")
    }
}
