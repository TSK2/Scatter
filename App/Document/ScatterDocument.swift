import ScatterCore
import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    /// `.scatter` 파일. Config/Info.plist 의 UTExportedTypeDeclarations 와 같은 식별자여야 한다.
    static let scatterBoard = UTType(exportedAs: "com.tsk2.scatter.board")
}

/// `.scatter` 파일 하나. 열기/저장/자동 저장/iCloud 는 DocumentGroup 이 처리한다.
struct ScatterDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.scatterBoard] }

    var board: Board

    init(board: Board = Board()) {
        self.board = board
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        do {
            board = try BoardCodec.decode(data).board
        } catch .unsupportedVersion {
            throw CocoaError(.fileReadUnsupportedScheme)
        } catch {
            throw CocoaError(.fileReadCorruptFile)
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: try BoardCodec.encode(board))
    }
}
