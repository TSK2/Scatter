/// 파일을 불러올 때 고친 내용 요약.
public struct IntegrityReport: Equatable, Sendable {
    public var removedDuplicateNotes = 0
    public var removedDanglingLinks = 0
    public var removedSelfLinks = 0
    public var removedDuplicateLinks = 0
    public var clampedNoteWidths = 0
    public var removedMissingImages = 0
    public var removedUnusedAssets = 0

    public init() {}

    public var isClean: Bool { self == IntegrityReport() }
}

extension Board {
    /// 깨진 데이터를 정리한다. ([05-data-model](../../../../../docs/05-data-model.md) 4절)
    ///
    /// - 같은 ID의 노트가 여러 개면 처음 것만 남김
    /// - 없는 노트를 가리키는 링크 제거
    /// - 자기 자신을 잇는 링크 제거
    /// - 같은 두 노트를 잇는 링크는 방향과 상관없이 하나만 남김
    /// - 너비가 최소값보다 작은 노트는 최소값으로 맞춤
    @discardableResult
    public mutating func repair() -> IntegrityReport {
        var report = IntegrityReport()

        var seenNotes = Set<String>()
        let noteCountBefore = notes.count
        notes = notes.filter { seenNotes.insert($0.id).inserted }
        report.removedDuplicateNotes = noteCountBefore - notes.count

        for i in notes.indices where notes[i].w < Note.minWidth {
            notes[i].w = Note.minWidth
            report.clampedNoteWidths += 1
        }

        // 없는 이미지를 가리키는 노트는 이미지 표시만 지운다 (글자는 남김)
        for i in notes.indices {
            if let key = notes[i].image, assets[key] == nil {
                notes[i].image = nil
                report.removedMissingImages += 1
            }
        }
        report.removedUnusedAssets = pruneAssets()

        var seenPairs = Set<Link.EndpointKey>()
        var kept: [Link] = []
        kept.reserveCapacity(links.count)
        for link in links {
            if !seenNotes.contains(link.from) || !seenNotes.contains(link.to) {
                report.removedDanglingLinks += 1
            } else if link.from == link.to {
                report.removedSelfLinks += 1
            } else if !seenPairs.insert(link.endpointKey).inserted {
                report.removedDuplicateLinks += 1
            } else {
                kept.append(link)
            }
        }
        links = kept

        return report
    }
}
