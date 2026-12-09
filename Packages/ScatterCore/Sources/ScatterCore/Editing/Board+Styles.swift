import Foundation

/// 노트 스타일·프리셋·검색.
extension Board {
    /// 선택한 노트에 개별 스타일을 덧씌운다. `change` 에서 지정한 항목만 바뀐다.
    public mutating func applyOverride(_ change: NoteStyleOverride, to ids: Set<String>) {
        for i in notes.indices where ids.contains(notes[i].id) {
            var o = notes[i].overrides ?? NoteStyleOverride()
            if let v = change.fill { o.fill = v }
            if let v = change.stroke { o.stroke = v }
            if let v = change.textColor { o.textColor = v }
            if let v = change.border { o.border = v }
            if let v = change.fontSize { o.fontSize = v }
            notes[i].overrides = o.isEmpty ? nil : o
        }
    }

    /// 프리셋을 적용하고 개별 스타일은 지운다. `name` 이 nil 이면 기본 스타일로.
    public mutating func applyPreset(_ name: String?, to ids: Set<String>) {
        let key = name.flatMap { styles[$0] == nil ? nil : $0 }
        for i in notes.indices where ids.contains(notes[i].id) {
            notes[i].style = key
            notes[i].overrides = nil
        }
    }

    /// 노트에 지금 보이는 스타일을 프리셋으로 저장하고, 그 노트에 바로 적용한다.
    @discardableResult
    public mutating func savePreset(named rawName: String, from id: String) -> String? {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let note = note(id: id) else { return nil }
        styles[name] = resolvedStyle(for: note)
        applyPreset(name, to: [id])
        return name
    }

    /// 프리셋을 지운다. 그 프리셋을 쓰던 노트는 기본 스타일 + 원래 보이던 모습을 개별 스타일로 유지.
    public mutating func deletePreset(_ name: String) {
        guard let style = styles[name] else { return }
        for i in notes.indices where notes[i].style == name {
            let o = notes[i].overrides
            notes[i].style = nil
            notes[i].overrides = NoteStyleOverride(
                fill: o?.fill ?? style.fill,
                stroke: o?.stroke ?? style.stroke,
                textColor: o?.textColor ?? style.textColor,
                border: o?.border ?? style.border,
                fontSize: o?.fontSize ?? style.fontSize
            )
        }
        styles[name] = nil
    }

    /// 프리셋 이름 (가나다순)
    public var presetNames: [String] {
        styles.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    // MARK: - 검색

    /// 글자에 `query` 가 들어 있는 노트 (대소문자·악센트 무시, 서식 기호 무시). 화면 순서(위→아래, 왼→오).
    public func noteIDs(matching query: String) -> [String] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        return notes
            .filter { Board.plainText($0.text).range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            .sorted { ($0.y, $0.x) < ($1.y, $1.x) }
            .map(\.id)
    }

    /// 서식 기호(`**`, `*`, `~~`)를 뺀 글자
    public static func plainText(_ text: String) -> String {
        text.replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "~~", with: "")
            .replacingOccurrences(of: "*", with: "")
    }
}
