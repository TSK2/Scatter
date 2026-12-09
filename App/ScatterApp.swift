import SwiftUI

@main
struct ScatterApp: App {
    var body: some Scene {
        DocumentGroup(newDocument: ScatterDocument()) { file in
            BoardView(
                document: file.$document,
                fileName: file.fileURL?.deletingPathExtension().lastPathComponent,
                fileURL: file.fileURL
            )
        }
        .commands { BoardCommands() }
    }
}
