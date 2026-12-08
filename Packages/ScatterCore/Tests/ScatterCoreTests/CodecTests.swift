import Foundation
import Testing
@testable import ScatterCore

@Suite("파일 입출력")
struct CodecTests {
    /// 저장소 루트의 fixtures/<name>.scatter
    /// (이 파일 위치: Packages/ScatterCore/Tests/ScatterCoreTests/CodecTests.swift)
    private func fixture(_ name: String) throws -> Data {
        let repoRoot = URL(filePath: #filePath)
            .deletingLastPathComponent() // ScatterCoreTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // ScatterCore
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // 저장소 루트
        return try Data(contentsOf: repoRoot.appending(path: "fixtures/\(name).scatter"))
    }

    @Test func 저장_후_다시_열면_같다() throws {
        let now = Date(timeIntervalSince1970: 1_765_000_000) // 초 단위 (ISO8601은 소수점 미보존)
        let board = Board(
            title: "왕복 테스트",
            now: now,
            styles: ["title": NoteStyle(border: .rounded, fontSize: 18)],
            notes: [
                Note(id: "A", x: 0, y: 0, text: "**제목**", style: "title"),
                Note(id: "B", x: 240, y: 60, text: "하위 생각", overrides: NoteStyleOverride(textColor: "#C00000")),
            ],
            links: [Link(id: "L", from: "A", to: "B", kind: .solid, arrow: .forward)],
            regions: [Region(id: "R", x: -20, y: -20, w: 400, h: 200, title: "묶음")]
        )
        let data = try BoardCodec.encode(board)
        let loaded = try BoardCodec.decode(data)
        #expect(loaded.board == board)
        #expect(loaded.report.isClean)
    }

    @Test func 저장_결과는_결정적() throws {
        let board = Board(title: "x", now: Date(timeIntervalSince1970: 0), notes: [Note(id: "A", x: 1, y: 2)])
        #expect(try BoardCodec.encode(board) == BoardCodec.encode(board))
    }

    @Test func 예제_파일_minimal() throws {
        let loaded = try BoardCodec.decode(fixture("minimal"))
        #expect(loaded.board.notes.isEmpty)
        #expect(loaded.board.settings == Board.Settings())
    }

    @Test func 예제_파일_basic() throws {
        let loaded = try BoardCodec.decode(fixture("basic"))
        #expect(loaded.board.meta.title == "졸업 프로젝트 아이디어")
        #expect(loaded.board.notes.count == 4)
        #expect(loaded.board.links.count == 3)
        #expect(loaded.board.regions.count == 1)
        #expect(loaded.report.isClean)
    }

    @Test func 예제_파일_broken은_고쳐서_연다() throws {
        let loaded = try BoardCodec.decode(fixture("broken"))
        #expect(loaded.board.notes.count == 2)
        #expect(loaded.board.links.count == 1)
        #expect(loaded.report.removedDanglingLinks == 1)
        #expect(loaded.report.removedSelfLinks == 1)
        #expect(loaded.report.removedDuplicateLinks == 1)
        #expect(loaded.report.removedDuplicateNotes == 1)
    }

    @Test func 다른_형식_파일은_거부() {
        let data = Data(#"{"format":"canvas","version":1}"#.utf8)
        #expect(throws: BoardCodec.DecodeError.notScatterFile) { try BoardCodec.decode(data) }
    }

    @Test func 미래_버전_파일은_거부() {
        let data = Data(#"{"format":"scatter","version":99}"#.utf8)
        #expect(throws: BoardCodec.DecodeError.unsupportedVersion(99)) { try BoardCodec.decode(data) }
    }

    @Test func JSON이_아니면_거부() {
        #expect(throws: BoardCodec.DecodeError.self) { try BoardCodec.decode(Data("hello".utf8)) }
    }
}
