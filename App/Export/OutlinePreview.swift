import ScatterCore
import SwiftUI

/// Markdown·OPML 내보내기 전에 보드가 어떤 순서·위계의 목차가 되는지 보여 준다.
/// (사용자 테스트: "흩어진 노트가 목차로 어떻게 나오는지 미리 알고 싶다", "영역을 장으로")
struct OutlinePreview: View {
    enum Format: String, CaseIterable, Identifiable {
        case markdown, opml
        var id: String { rawValue }
    }

    let board: Board
    let title: String
    @State var format: Format
    var onSave: (Format, OutlineExport.Options) -> Void
    var onClose: () -> Void

    @State private var regionsAsSections = true
    @State private var includeImages = false
    @State private var copied = false

    init(board: Board, title: String, format: Format,
         onSave: @escaping (Format, OutlineExport.Options) -> Void, onClose: @escaping () -> Void)
    {
        self.board = board
        self.title = title
        _format = State(initialValue: format)
        self.onSave = onSave
        self.onClose = onClose
    }

    private var options: OutlineExport.Options {
        OutlineExport.Options(title: title, regionsAsSections: regionsAsSections, includeImages: includeImages)
    }

    private struct Row: Identifiable {
        let id: Int
        let depth: Int
        let text: String
        let isChapter: Bool
    }

    private var rows: [Row] {
        var out: [Row] = []
        let sections = OutlineExport.sections(board, options: options)
        func walk(_ nodes: [OutlineNode], _ depth: Int) {
            for n in nodes {
                out.append(Row(id: out.count, depth: depth, text: n.text, isChapter: false))
                walk(n.children, depth + 1)
            }
        }
        for section in sections {
            if section.title != nil || sections.count > 1 {
                out.append(Row(id: out.count, depth: 0, text: section.title ?? String(localized: "기타"), isChapter: true))
            }
            walk(section.nodes, 0)
        }
        return out
    }

    private var exported: String {
        format == .markdown ? OutlineExport.markdown(board, options: options) : OutlineExport.opml(board, options: options)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("배경 영역을 장으로 나누기", isOn: $regionsAsSections)
                        .disabled(board.regions.isEmpty)
                        .accessibilityIdentifier("outline.sections")
                    Toggle("글자 없는 이미지 노트 넣기", isOn: $includeImages)
                        .accessibilityIdentifier("outline.images")
                }

                Section {
                    ForEach(rows) { row in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            if row.isChapter {
                                Image(systemName: "bookmark.fill").foregroundStyle(.tint).font(.caption)
                            } else {
                                Text(row.depth == 0 ? "●" : "◦").foregroundStyle(.secondary)
                            }
                            Text(row.text.replacingOccurrences(of: "\n", with: " "))
                                .font(row.isChapter ? .headline : .body)
                                .fontWeight(!row.isChapter && row.depth == 0 ? .semibold : nil)
                                .lineLimit(2)
                        }
                        .padding(.leading, CGFloat(row.depth) * 22 + (row.isChapter ? 0 : 8))
                        .accessibilityIdentifier(row.isChapter ? "outline.chapter" : "outline.row")
                    }
                } header: {
                    Text("목차 미리보기 — \(title)")
                } footer: {
                    Text("배경 영역 하나가 장(##) 하나가 돼요. 장 안에서는 연결선으로 이어진 노트끼리 묶이고, 묶음의 맨 위 노트(스타일 프리셋이 있으면 그 노트)가 항목이 되며, 연결을 따라 가까운 노트가 아래 단계가 돼요. 같은 단계는 위→아래, 왼쪽→오른쪽 순서예요. 영역 밖 노트는 '기타'에 들어가요.")
                }

                Section("파일 내용") {
                    Text(exported)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .lineLimit(40)
                        .accessibilityIdentifier("outline.raw")
                }
            }
            .navigationTitle("목차로 내보내기")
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
                    Button("파일로 저장") { onSave(format, options) }
                        .accessibilityIdentifier("outline.save")
                }
            }
        }
        .frame(minWidth: 420, minHeight: 480)
    }
}
