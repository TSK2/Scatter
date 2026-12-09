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
    /// 고른 노트를 배경 영역으로 묶기
    var onGroup: () -> Void
    /// 고른 노트가 없으면 흐리게 (자리는 그대로 → 펜으로 감으로 눌러도 버튼 자리가 안 바뀜)
    var canGroup: Bool

    var body: some View {
        HStack(spacing: 4) {
            button("새 노트", caption: "새 노트", systemImage: "plus", id: "bar.newNote", action: onNewNote)

            Button {
                selectMode.toggle()
                if selectMode { connectMode = false }
            } label: {
                item("rectangle.dashed", "여러 개 선택", on: selectMode)
            }
            .accessibilityLabel("선택 모드")
            .accessibilityValue(selectMode ? Text("켜짐") : Text("꺼짐"))
            .accessibilityIdentifier("bar.selectMode")

            Button {
                connectMode.toggle()
                if connectMode { selectMode = false }
            } label: {
                item("scribble", "선 긋기", on: connectMode)
            }
            .accessibilityLabel("연결 그리기")
            .accessibilityValue(connectMode ? Text("켜짐") : Text("꺼짐"))
            .accessibilityIdentifier("bar.connectMode")

            button("영역으로 묶기", caption: "영역으로 묶기", systemImage: "square.dashed.inset.filled",
                   id: "bar.group", action: onGroup)
                .disabled(!canGroup)
                // 꺼져 있어도 자리와 모양은 보이게 (다크 모드에서 거의 안 보였음)
                .foregroundStyle(canGroup ? Color.accentColor : Color.secondary.opacity(0.6))

            Divider().frame(height: 24)

            button("실행 취소", caption: "되돌리기", systemImage: "arrow.uturn.backward", id: "bar.undo", action: onUndo)
            button("다시 실행", caption: "다시", systemImage: "arrow.uturn.forward", id: "bar.redo", action: onRedo)
        }
        .font(.system(size: 18, weight: .medium))
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 8, y: 2)

    }

    /// 아이콘 + 아래 작은 이름 (아이콘만으로는 뜻을 모른다는 사용자 테스트 결과)
    private func item(_ systemImage: String, _ caption: LocalizedStringKey, on: Bool = false) -> some View {
        VStack(spacing: 1) {
            Image(systemName: systemImage).frame(height: 24)
            Text(caption).font(.system(size: 10, weight: .regular))
        }
        .frame(width: 58, height: 48)
        .background(on ? Color.accentColor.opacity(0.2) : .clear, in: RoundedRectangle(cornerRadius: 14))
        .contentShape(Rectangle())
    }

    private func button(
        _ title: LocalizedStringKey, caption: LocalizedStringKey, systemImage: String, id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            item(systemImage, caption)
        }
        .accessibilityLabel(title)
        .accessibilityIdentifier(id)
        .hoverEffect(.highlight)
    }
}
#endif
