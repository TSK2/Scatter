import Foundation

/// `.scatter` 파일 ↔ `Board` 변환.
public enum BoardCodec {
    public enum DecodeError: Error, Equatable, Sendable {
        /// JSON이 아니거나 구조가 맞지 않음
        case invalidData(String)
        /// `format` 이 "scatter" 가 아님
        case notScatterFile
        /// 이 앱보다 새 버전에서 만든 파일
        case unsupportedVersion(Int)
    }

    public struct Loaded: Sendable {
        public var board: Board
        public var report: IntegrityReport
    }

    private struct Header: Decodable {
        let format: String?
        let version: Int?
    }

    // MARK: - Decode

    public static func decode(_ data: Data) throws(DecodeError) -> Loaded {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let header: Header
        do {
            header = try decoder.decode(Header.self, from: data)
        } catch {
            throw .invalidData(String(describing: error))
        }
        guard header.format == Board.formatName else { throw .notScatterFile }
        guard let version = header.version, version <= Board.currentVersion else {
            throw .unsupportedVersion(header.version ?? -1)
        }

        var board: Board
        do {
            board = try decoder.decode(Board.self, from: data)
        } catch {
            throw .invalidData(String(describing: error))
        }
        // 이후 버전이 생기면 여기서 마이그레이션: if board.version < 2 { ... }
        let report = board.repair()
        return Loaded(board: board, report: report)
    }

    // MARK: - Encode

    /// 사람이 읽고 git diff 하기 좋도록 들여쓰기 + 키 정렬.
    /// 좌표는 소수점 이하를 버리지 않고 그대로 저장한다 (반올림은 편집 단계에서).
    public static func encode(_ board: Board) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(board)
    }
}
