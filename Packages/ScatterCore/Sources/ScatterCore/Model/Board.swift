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

        /// 보드 배경 무늬
        public enum Pattern: String, Codable, Sendable, CaseIterable { case none, dots, grid, lines }

        public var gridSnap: Bool
        public var theme: Theme?
        /// 보드 배경색 `#RRGGBB`. nil 이면 시스템 기본 (라이트/다크 모드를 따라감)
        public var background: String?
        /// 배경 무늬. nil 이면 없음
        public var pattern: Pattern?

        public init(gridSnap: Bool = false, theme: Theme? = nil, background: String? = nil, pattern: Pattern? = nil) {
            self.gridSnap = gridSnap
            self.theme = theme
            self.background = background
            self.pattern = pattern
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
    /// 이미지 노트가 쓰는 이미지 (키 = ImageAsset ID)
    public var assets: [String: ImageAsset]

    public init(
        title: String = "제목 없음",
        now: Date = Date(),
        settings: Settings = Settings(),
        styles: [String: NoteStyle] = [:],
        notes: [Note] = [],
        links: [Link] = [],
        regions: [Region] = [],
        assets: [String: ImageAsset] = [:]
    ) {
        format = Board.formatName
        version = Board.currentVersion
        meta = Meta(title: title, createdAt: now, updatedAt: now)
        self.settings = settings
        self.styles = styles
        self.notes = notes
        self.links = links
        self.regions = regions
        self.assets = assets
    }

    private enum CodingKeys: String, CodingKey {
        case format, version, meta, settings, styles, notes, links, regions, assets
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
        assets = try c.decodeIfPresent([String: ImageAsset].self, forKey: .assets) ?? [:]
    }

    // 이미지가 없으면 "assets" 키를 아예 쓰지 않는다 (예전 파일과 똑같은 모양 유지)
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(format, forKey: .format)
        try c.encode(version, forKey: .version)
        try c.encode(meta, forKey: .meta)
        try c.encode(settings, forKey: .settings)
        try c.encode(styles, forKey: .styles)
        try c.encode(notes, forKey: .notes)
        try c.encode(links, forKey: .links)
        try c.encode(regions, forKey: .regions)
        if !assets.isEmpty { try c.encode(assets, forKey: .assets) }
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
