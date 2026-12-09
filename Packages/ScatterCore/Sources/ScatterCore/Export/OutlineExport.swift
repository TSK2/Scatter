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
    public static func tree(_ board: Board) -> [OutlineNode] {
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

            func build(_ id: String) -> OutlineNode {
                let note = byID[id]!
                let text = note.image != nil && note.text.isEmpty ? "[이미지]" : note.text
                return OutlineNode(
                    text: text,
                    children: children[id, default: []].sorted(by: order).map(build)
                )
            }
            roots.append((root, build(root)))
        }
        return roots.sorted { order($0.root, $1.root) }.map(\.node)
    }

    // MARK: - Markdown

    public static func markdown(_ board: Board) -> String {
        var out = "# \(board.meta.title)\n\n"
        func write(_ node: OutlineNode, depth: Int) {
            let indent = String(repeating: "  ", count: depth)
            out += "\(indent)- \(oneLine(node.text))\n"
            for child in node.children { write(child, depth: depth + 1) }
        }
        for root in tree(board) { write(root, depth: 0) }
        return out
    }

    // MARK: - OPML

    public static func opml(_ board: Board) -> String {
        var out = """
        <?xml version="1.0" encoding="UTF-8"?>
        <opml version="2.0">
        <head><title>\(SVGExport.escape(board.meta.title))</title></head>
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
        for root in tree(board) { write(root, depth: 0) }
        out += "</body>\n</opml>\n"
        return out
    }

    /// 여러 줄 노트는 한 줄로 (줄바꿈 → 공백)
    static func oneLine(_ text: String) -> String {
        text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " ")
    }
}
