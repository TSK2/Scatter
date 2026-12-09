import ScatterCore
import SwiftUI

/// Markdown·OPML 내보내기 전에 보드가 어떤 순서·위계의 개요가 되는지 보여 준다.
/// (사용자 테스트: "흩어진 노트가 목차로 어떻게 나오는지 미리 알고 싶다")
struct OutlinePreview: View {
    enum Format: String, CaseIterable, Identifiable {
        case markdown, opml
        var id: String { rawValue }
    }

    let board: Board
    @State var format: Format
    var onSave: (Format) -> Void
    var onClose: () -> Void

    @State private var copied = false

    private var rows: [(depth: Int, text: String)] {
        var out: [(Int, String)] = []
        func walk(_ nodes: [OutlineNode], _ depth: Int) {
            for n in nodes {
                out.append((depth, n.text.isEmpty ? "[이미지]" : n.text))
                walk(n.children, depth + 1)
            }
        }
        walk(OutlineExport.tree(board), 0)
        return out
    }

    private var exported: String {
        format == .markdown ? OutlineExport.markdown(board) : OutlineExport.opml(board)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(row.depth == 0 ? "●" : "◦").foregroundStyle(.secondary)
                            Text(row.text.replacingOccurrences(of: "\n", with: " "))
                                .fontWeight(row.depth == 0 ? .semibold : .regular)
                                .lineLimit(2)
                        }
                        .padding(.leading, CGFloat(row.depth) * 22)
                        .accessibilityIdentifier("outline.row")
                    }
                } header: {
                    Text("개요 미리보기 (\(rows.count)개 항목)")
                } footer: {
                    Text("연결선으로 이어진 노트끼리 하나의 묶음이 돼요. 묶음의 맨 위 노트(스타일 프리셋이 있으면 그 노트)가 제목이 되고, 거기서 연결을 따라 가까운 노트가 아래 단계가 돼요. 같은 단계는 위→아래, 왼쪽→오른쪽 순서예요. 연결 안 된 노트는 따로 한 줄씩 들어가요.")
                }

                Section("파일 내용") {
                    Text(exported)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .lineLimit(40)
                        .accessibilityIdentifier("outline.raw")
                }
            }
            .navigationTitle("개요로 내보내기")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .safeAreaInset(edge: .top) {
                Picker("형식", selection: $format) {
                    Text("Markdown").tag(Format.markdown)
                    Text("OPML").tag(Format.opml)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .accessibilityIdentifier("outline.format")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기", action: onClose)
                }
                ToolbarItemGroup(placement: .confirmationAction) {
                    Button(copied ? "복사됨" : "복사") {
                        Clipboard.writeText(exported)
                        copied = true
                    }
                    .accessibilityIdentifier("outline.copy")
                    Button("파일로 저장") { onSave(format) }
                        .accessibilityIdentifier("outline.save")
                }
            }
        }
        .frame(minWidth: 420, minHeight: 480)
    }
}
