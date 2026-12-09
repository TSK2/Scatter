/// 정렬 기준
public enum AlignEdge: String, CaseIterable, Sendable {
    case left, centerX, right
    case top, centerY, bottom
}

public enum LayoutAxis: Sendable {
    case horizontal, vertical
}

/// 정렬·분배·쌓기·격자. 높이는 렌더링해야 알 수 있으므로 호출하는 쪽에서 넘겨준다.
extension Board {
    public static let gridSize: Double = 10

    public static func snap(_ v: Double, grid: Double = Board.gridSize) -> Double {
        (v / grid).rounded() * grid
    }

    /// 선택한 노트들의 왼쪽 위를 격자에 맞춘다.
    public mutating func snapToGrid(_ ids: Set<String>, grid: Double = Board.gridSize) {
        for i in notes.indices where ids.contains(notes[i].id) {
            notes[i].x = Board.snap(notes[i].x, grid: grid)
            notes[i].y = Board.snap(notes[i].y, grid: grid)
        }
    }

    /// 선택한 노트들을 한쪽 기준선에 맞춘다. (노트 2개 이상)
    public mutating func align(_ ids: Set<String>, to edge: AlignEdge, height: (String) -> Double) {
        let picked = notes.indices.filter { ids.contains(notes[$0].id) }
        guard picked.count >= 2 else { return }
        let rects = picked.map { rect(of: notes[$0], height: height(notes[$0].id)) }

        let target: Double = switch edge {
        case .left: rects.map(\.minX).min()!
        case .right: rects.map(\.maxX).max()!
        case .top: rects.map(\.minY).min()!
        case .bottom: rects.map(\.maxY).max()!
        case .centerX: (rects.map(\.minX).min()! + rects.map(\.maxX).max()!) / 2
        case .centerY: (rects.map(\.minY).min()! + rects.map(\.maxY).max()!) / 2
        }

        for (i, r) in zip(picked, rects) {
            switch edge {
            case .left: notes[i].x = target
            case .right: notes[i].x = target - r.w
            case .centerX: notes[i].x = target - r.w / 2
            case .top: notes[i].y = target
            case .bottom: notes[i].y = target - r.h
            case .centerY: notes[i].y = target - r.h / 2
            }
            notes[i].x = notes[i].x.rounded()
            notes[i].y = notes[i].y.rounded()
        }
    }

    /// 양 끝 노트는 그대로 두고, 사이 노트들의 간격을 똑같이 맞춘다. (노트 3개 이상)
    public mutating func distribute(_ ids: Set<String>, along axis: LayoutAxis, height: (String) -> Double) {
        var picked = notes.indices.filter { ids.contains(notes[$0].id) }
        guard picked.count >= 3 else { return }
        func r(_ i: Int) -> Rect { rect(of: notes[i], height: height(notes[i].id)) }

        switch axis {
        case .horizontal:
            picked.sort { r($0).minX < r($1).minX }
            let total = picked.map { r($0).w }.reduce(0, +)
            let span = r(picked.last!).maxX - r(picked.first!).minX
            let gap = (span - total) / Double(picked.count - 1)
            var x = r(picked.first!).minX
            for i in picked {
                notes[i].x = x.rounded()
                x += notes[i].w + gap
            }
        case .vertical:
            picked.sort { r($0).minY < r($1).minY }
            let heights = picked.map { r($0).h }
            let span = r(picked.last!).maxY - r(picked.first!).minY
            let gap = (span - heights.reduce(0, +)) / Double(picked.count - 1)
            var y = r(picked.first!).minY
            for (i, h) in zip(picked, heights) {
                notes[i].y = y.rounded()
                y += h + gap
            }
        }
    }

    /// 선택한 노트들을 맨 위 노트 아래로 차례로 붙여 쌓는다 (Scapple 의 Stack).
    /// 순서는 위→아래, 같은 높이면 왼쪽→오른쪽.
    public mutating func stack(_ ids: Set<String>, spacing: Double = 6, height: (String) -> Double) {
        var picked = notes.indices.filter { ids.contains(notes[$0].id) }
        guard picked.count >= 2 else { return }
        picked.sort { (notes[$0].y, notes[$0].x) < (notes[$1].y, notes[$1].x) }
        let x = notes[picked[0]].x
        var y = notes[picked[0]].y
        for i in picked {
            notes[i].x = x
            notes[i].y = y.rounded()
            y += height(notes[i].id) + spacing
        }
    }
}
