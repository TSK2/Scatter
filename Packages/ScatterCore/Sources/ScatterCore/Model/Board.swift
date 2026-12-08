import Foundation

/// `.scatter` 파일 하나에 해당하는 보드 전체.
public struct Board: Codable, Equatable, Sendable {
    public static let formatName = "scatter"
    public static let currentVersion = 1

    public struct Meta: Codable, Equatable, Sendable {
        public var title: String
        public var createdAt: Date
        public var updatedAt: Date

        public init(title: String, createdAt: Date, updatedAt: Date) {
            self.title = title
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    public struct Settings: Codable, Equatable, Sendable {
        public enum Theme: String, Codable, Sendable { case light, dark }

        public var gridSnap: Bool
        public var theme: Theme?

        public init(gridSnap: Bool = false, theme: Theme? = nil) {
            self.gridSnap = gridSnap
            self.theme = theme
        }
    }

    public var format: String
    public var version: Int
    public var meta: Meta
    public var settings: Settings
    public var styles: [String: NoteStyle]
    public var notes: [Note]
    public var links: [Link]
    public var regions: [Region]

    public init(
        title: String = "제목 없음",
        now: Date = Date(),
        settings: Settings = Settings(),
        styles: [String: NoteStyle] = [:],
        notes: [Note] = [],
        links: [Link] = [],
        regions: [Region] = []
    ) {
        format = Board.formatName
        version = Board.currentVersion
        meta = Meta(title: title, createdAt: now, updatedAt: now)
        self.settings = settings
        self.styles = styles
        self.notes = notes
        self.links = links
        self.regions = regions
    }

    // 필수가 아닌 항목은 파일에 없어도 열 수 있게 한다.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        format = try c.decode(String.self, forKey: .format)
        version = try c.decode(Int.self, forKey: .version)
        meta = try c.decode(Meta.self, forKey: .meta)
        settings = try c.decodeIfPresent(Settings.self, forKey: .settings) ?? Settings()
        styles = try c.decodeIfPresent([String: NoteStyle].self, forKey: .styles) ?? [:]
        notes = try c.decodeIfPresent([Note].self, forKey: .notes) ?? []
        links = try c.decodeIfPresent([Link].self, forKey: .links) ?? []
        regions = try c.decodeIfPresent([Region].self, forKey: .regions) ?? []
    }

    // MARK: - 조회

    public func note(id: String) -> Note? {
        notes.first { $0.id == id }
    }

    /// 노트에 실제로 적용될 스타일 (프리셋 + 개별 지정).
    public func resolvedStyle(for note: Note) -> NoteStyle {
        let base = note.style.flatMap { styles[$0] } ?? .plain
        return note.overrides?.applied(to: base) ?? base
    }
}
