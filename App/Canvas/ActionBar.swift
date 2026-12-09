#if os(iOS)
import SwiftUI

/// iPad·iPhone 화면 아래에 떠 있는 동작 바.
/// 키보드·단축키를 모르는 사용자도 터치만으로 주요 동작을 할 수 있게 한다. (docs/06-ui-ux.md)
struct ActionBar: View {
    @Binding var selectMode: Bool
    @Binding var connectMode: Bool
    var onNewNote: () -> Void
    var onUndo: () -> Void
    var onRedo: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            button("새 노트", systemImage: "plus", id: "bar.newNote", action: onNewNote)

            Button {
                selectMode.toggle()
                if selectMode { connectMode = false }
            } label: {
                Image(systemName: "rectangle.dashed")
                    .frame(width: 44, height: 44)
                    .background(selectMode ? Color.accentColor.opacity(0.2) : .clear, in: Circle())
            }
            .accessibilityLabel("선택 모드")
            .accessibilityValue(selectMode ? Text("켜짐") : Text("꺼짐"))
            .accessibilityIdentifier("bar.selectMode")

            Button {
                connectMode.toggle()
                if connectMode { selectMode = false }
            } label: {
                Image(systemName: "scribble")
                    .frame(width: 44, height: 44)
                    .background(connectMode ? Color.accentColor.opacity(0.2) : .clear, in: Circle())
            }
            .accessibilityLabel("연결 그리기")
            .accessibilityValue(connectMode ? Text("켜짐") : Text("꺼짐"))
            .accessibilityIdentifier("bar.connectMode")

            Divider().frame(height: 24)

            button("실행 취소", systemImage: "arrow.uturn.backward", id: "bar.undo", action: onUndo)
            button("다시 실행", systemImage: "arrow.uturn.forward", id: "bar.redo", action: onRedo)
        }
        .font(.system(size: 18, weight: .medium))
        .padding(.horizontal, 8)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
    }

    private func button(_ title: LocalizedStringKey, systemImage: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage).frame(width: 44, height: 44)
        }
        .accessibilityLabel(title)
        .accessibilityIdentifier(id)
        .hoverEffect(.highlight)
    }
}
#endif
