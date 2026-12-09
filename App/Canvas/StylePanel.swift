import ScatterCore
import SwiftUI

/// 선택한 노트들 사이 연결선의 현재 모양 (스타일 패널 표시용)
struct LinkSummary: Equatable {
    var count: Int
    var kind: LinkKind
    var arrow: LinkArrow
    var color: String?
    var width: Double
    var curved: Bool
}

/// 스타일 패널 (툴바 🎨). 노트를 고르면 노트 스타일(+ 노트 사이 연결선), 배경 영역을 고르면 영역 색·제목.
struct StylePanel: View {
    enum Target {
        case notes(current: NoteStyle, presetName: String?, links: LinkSummary?)
        case region(Region)
        /// 아무것도 고르지 않았을 때: 보드 꾸미기 (배경색·무늬)
        case board(Board.Settings)
    }

    static let boardColors = ["", "#FFFDF5", "#FFF8E1", "#E3F2FD", "#E8F5E9", "#F3E5F5", "#ECEFF1", "#1E2A3A", "#111111"]

    static let fills = ["", "#FFF6D5", "#FFE4E1", "#E3F2FD", "#E8F5E9", "#F3E5F5", "#FFF3E0", "#ECEFF1", "#FFFFFF"]
    static let textColors = ["", "#C62828", "#1565C0", "#2E7D32", "#6A1B9A", "#EF6C00"]
    static let strokeColors = ["", "#424242", "#C62828", "#1565C0", "#2E7D32", "#D4A72C"]
    static let regionColors = ["#E8F0FE", "#FFF6D5", "#FFE4E1", "#E8F5E9", "#F3E5F5", "#ECEFF1"]
    static let lineColors = ["", "#424242", "#C62828", "#1565C0", "#2E7D32", "#6A1B9A", "#EF6C00"]

    let target: Target
    let presets: [String]
    var onOverride: (NoteStyleOverride) -> Void
    var onApplyPreset: (String?) -> Void
    var onSavePreset: (String) -> Void
    var onDeletePreset: (String) -> Void
    var onLinkStyle: (LinkStyleChange) -> Void
    var onRegionColor: (String) -> Void
    var onRegionTitle: (String) -> Void
    var onDeleteRegion: () -> Void
    var onBackground: (String?) -> Void = { _ in }
    var onPattern: (Board.Settings.Pattern) -> Void = { _ in }

    @State private var presetName = ""
    @State private var showFonts = false
    @State private var regionTitle = ""

    var body: some View {
        Form {
            switch target {
            case let .notes(current, presetName, links):
                noteSections(current, activePreset: presetName)
                if let links { linkSections(links) }
            case let .region(region):
                regionSections(region)
            case let .board(settings):
                boardSections(settings)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 300)
        .accessibilityIdentifier("panel.style")
    }

    // MARK: - 노트

    @ViewBuilder
    private func noteSections(_ current: NoteStyle, activePreset: String?) -> some View {
        Section("빠른 스타일") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                ForEach(QuickStyle.allCases, id: \.self) { quick in
                    Button { onOverride(quick.override) } label: {
                        NoteChrome(style: quick.style, width: 92) {
                            Text(quick.title).lineLimit(1)
                        }
                        .font(.caption)
                        .scaleEffect(quick.style.fontSize > 18 ? 0.8 : 1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        // 글자만 있는 스타일(기본·제목)도 누르는 버튼으로 보이게 카드 바탕
                        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(quick.title)
                    .accessibilityIdentifier("quick.\(quick.rawValue)")
                }
            }
        }

        Section("모양") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 8)], spacing: 8) {
                ForEach(NoteBorder.allCases, id: \.self) { border in
                    Button { onOverride(NoteStyleOverride(border: border)) } label: {
                        VStack(spacing: 4) {
                            ShapeThumbnail(border: border)
                                .frame(width: 44, height: 28)
                            Text(border.title).font(.caption2)
                        }
                        .padding(4)
                        .background(
                            border == current.border ? Color.accentColor.opacity(0.15) : .clear,
                            in: RoundedRectangle(cornerRadius: 6)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(border.title)
                    .accessibilityIdentifier("shape.\(border.rawValue)")
                }
            }
            Picker("테두리 굵기", selection: Binding(
                get: { current.borderWidth },
                set: { onOverride(NoteStyleOverride(borderWidth: $0)) }
            )) {
                Text("가늘게").tag(1.0)
                Text("보통").tag(2.0)
                Text("굵게").tag(3.5)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("style.borderWidth")
            swatchRow("테두리색", Self.strokeColors, selected: current.stroke) {
                onOverride(NoteStyleOverride(stroke: $0.isEmpty ? "#00000000" : $0))
            }
        }

        Section("색") {
            swatchRow("배경색", Self.fills, selected: current.fill) {
                onOverride(NoteStyleOverride(fill: $0.isEmpty ? "#00000000" : $0))
            }
            swatchRow("글자색", Self.textColors, selected: current.textColor) {
                onOverride(NoteStyleOverride(textColor: $0))
            }
        }

        Section("글자") {
            Menu {
                Picker("글꼴", selection: Binding(get: { current.font }, set: { onOverride(NoteStyleOverride(font: $0)) })) {
                    ForEach(NoteFont.designs, id: \.self) { name in
                        Text(NoteFonts.title(name)).font(NoteFonts.font(name, size: 15)).tag(name)
                    }
                    Divider()
                    ForEach(NoteFonts.suggestions, id: \.name) { s in
                        Text(s.title).font(.custom(s.name, size: 15)).tag(s.name)
                    }
                }
                Divider()
                Button("다른 글꼴…", systemImage: "textformat") { showFonts = true }
            } label: {
                HStack {
                    Text("글꼴")
                    Spacer()
                    Text(NoteFonts.title(current.font)).font(NoteFonts.font(current.font, size: 15))
                    Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(.secondary)
                }
            }
            .accessibilityIdentifier("style.font")
            .sheet(isPresented: $showFonts) {
                FontListSheet(current: current.font) { onOverride(NoteStyleOverride(font: $0)) }
            }

            Picker("정렬", selection: Binding(
                get: { current.align },
                set: { onOverride(NoteStyleOverride(align: $0)) }
            )) {
                Image(systemName: "text.alignleft").accessibilityLabel("왼쪽 정렬").tag(TextAlign.leading)
                Image(systemName: "text.aligncenter").accessibilityLabel("가운데 정렬").tag(TextAlign.center)
                Image(systemName: "text.alignright").accessibilityLabel("오른쪽 정렬").tag(TextAlign.trailing)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("style.align")

            Stepper(value: Binding(
                get: { current.fontSize },
                set: { onOverride(NoteStyleOverride(fontSize: $0)) }
            ), in: 10...48, step: 2) {
                Text("글자 크기 \(Int(current.fontSize))")
            }
            .accessibilityIdentifier("style.fontSize")
        }

        Section("프리셋") {
            Button("기본 스타일로") { onApplyPreset(nil) }
            ForEach(presets, id: \.self) { name in
                HStack {
                    Button(name) { onApplyPreset(name) }
                    if name == activePreset { Image(systemName: "checkmark").foregroundStyle(.tint) }
                    Spacer()
                    Button("삭제", systemImage: "trash", role: .destructive) { onDeletePreset(name) }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                }
            }
            HStack {
                TextField("새 프리셋 이름", text: $presetName)
                    .accessibilityIdentifier("style.presetName")
                Button("지금 모양 저장") {
                    onSavePreset(presetName)
                    presetName = ""
                }
                .disabled(presetName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: - 연결선 (선택한 노트들 사이)

    @ViewBuilder
    private func linkSections(_ links: LinkSummary) -> some View {
        Section {
            Picker("선 종류", selection: Binding(get: { links.kind }, set: { onLinkStyle(.init(kind: $0)) })) {
                Text("점선").tag(LinkKind.dotted)
                Text("파선").tag(LinkKind.dashed)
                Text("실선").tag(LinkKind.solid)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("line.kind")

            Picker("굵기", selection: Binding(get: { links.width }, set: { onLinkStyle(.init(width: $0)) })) {
                Text("가늘게").tag(1.0)
                Text("보통").tag(BoardLink.defaultWidth)
                Text("굵게").tag(3.0)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("line.width")

            Picker("화살표", selection: Binding(get: { links.arrow }, set: { onLinkStyle(.init(arrow: $0)) })) {
                Text("없음").tag(LinkArrow.none)
                Text("→").tag(LinkArrow.forward)
                Text("←").tag(LinkArrow.backward)
                Text("↔").tag(LinkArrow.both)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("line.arrow")

            Toggle("곡선", isOn: Binding(get: { links.curved }, set: { onLinkStyle(.init(curved: $0)) }))
                .accessibilityIdentifier("line.curved")

            swatchRow("선 색", Self.lineColors, selected: links.color ?? "") {
                onLinkStyle(.init(color: .some($0.isEmpty ? nil : $0)))
            }
        } header: {
            Text("연결선 (선택한 노트 사이 \(links.count)개)")
        }
    }

    // MARK: - 보드 꾸미기

    @ViewBuilder
    private func boardSections(_ settings: Board.Settings) -> some View {
        Section {
            swatches(Self.boardColors, selected: settings.background ?? "") { onBackground($0.isEmpty ? nil : $0) }
        } header: {
            Text("보드 배경색")
        } footer: {
            Text("아무것도 고르지 않았을 때 여기서 보드를 꾸며요. 노트·영역을 누르면 그 모양을 바꿔요.")
        }
        Section("배경 무늬") {
            Picker("무늬", selection: Binding(get: { settings.pattern ?? .none }, set: { onPattern($0) })) {
                Text("없음").tag(Board.Settings.Pattern.none)
                Text("점").tag(Board.Settings.Pattern.dots)
                Text("격자").tag(Board.Settings.Pattern.grid)
                Text("줄").tag(Board.Settings.Pattern.lines)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("board.pattern")
        }
    }

    // MARK: - 배경 영역

    @ViewBuilder
    private func regionSections(_ region: Region) -> some View {
        Section("배경 영역 색") {
            swatches(Self.regionColors, selected: region.color, action: onRegionColor)
        }
        Section("제목") {
            TextField("제목 없음", text: $regionTitle)
                .onAppear { regionTitle = region.title ?? "" }
                .onSubmit { onRegionTitle(regionTitle) }
                .accessibilityIdentifier("style.regionTitle")
            Button("제목 적용") { onRegionTitle(regionTitle) }
        }
        Section {
            Button("배경 영역 삭제 (노트는 남음)", role: .destructive, action: onDeleteRegion)
        }
    }

    // MARK: - 색 견본

    private func swatchRow(
        _ title: LocalizedStringKey, _ colors: [String], selected: String, action: @escaping (String) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            swatches(colors, selected: selected, action: action)
        }
    }

    private func swatches(_ colors: [String], selected: String, action: @escaping (String) -> Void) -> some View {
        // 패널이 좁으면(세로 화면) 다음 줄로 넘어가게
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 28, maximum: 34), spacing: 8)], alignment: .leading, spacing: 8) {
            swatchButtons(colors, selected: selected, action: action)
            // 목록에 없는 색은 직접 고르기
            ColorPicker("직접 고르기", selection: Binding(
                get: { Color(hex: selected) ?? .gray },
                set: { if let hex = $0.hexString { action(hex) } }
            ), supportsOpacity: false)
            .labelsHidden()
            .frame(width: 28, height: 28)
            .accessibilityIdentifier("swatch.custom")
        }
    }

    @ViewBuilder
    private func swatchButtons(_ colors: [String], selected: String, action: @escaping (String) -> Void) -> some View {
        Group {
            ForEach(colors, id: \.self) { hex in
                Button { action(hex) } label: {
                    ZStack {
                        Circle()
                            .fill(Color(hex: hex) ?? .clear)
                            .overlay(Circle().stroke(Color.secondary.opacity(0.5), lineWidth: 1))
                        if hex.isEmpty || hex == "#00000000" {
                            Image(systemName: "slash.circle").foregroundStyle(.secondary)
                        }
                        if hex.caseInsensitiveCompare(selected) == .orderedSame
                            || (hex.isEmpty && (selected.isEmpty || selected == "#00000000"))
                        {
                            Image(systemName: "checkmark").font(.caption.bold())
                        }
                    }
                    .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(hex.isEmpty ? "기본" : hex)
                .accessibilityIdentifier("swatch.\(hex.isEmpty ? "none" : hex)")
            }
        }
    }
}

/// 연결선 모양 바꾸기 요청 (지정한 항목만 바뀐다)
struct LinkStyleChange {
    var kind: LinkKind?
    var arrow: LinkArrow?
    /// .some(nil) 이면 기본 색으로 되돌림
    var color: String??
    var width: Double?
    var curved: Bool?
}

/// 모양 고르기 칸의 작은 미리보기
private struct ShapeThumbnail: View {
    let border: NoteBorder

    var body: some View {
        let shape = NoteShape(border: border)
        ZStack {
            shape.fill(border == .sticky ? Color(hex: "#FFF59D")! : Color.secondary.opacity(0.08))
                .shadow(color: border == .sticky ? .black.opacity(0.25) : .clear, radius: 1.5, y: 1)
            if border != .none && border != .sticky {
                shape.stroke(Color.secondary, style: StrokeStyle(lineWidth: 1.2, dash: border == .dashed ? [4, 3] : []))
            }
            Text("가").font(.caption2).foregroundStyle(.secondary)
        }
    }
}

extension NoteBorder {
    var title: LocalizedStringKey {
        switch self {
        case .none: "글자만"
        case .square: "사각형"
        case .rounded: "둥근 사각형"
        case .ellipse: "타원"
        case .cloud: "구름"
        case .sticky: "메모지"
        case .dashed: "파선 상자"
        }
    }
}

extension QuickStyle {
    var title: LocalizedStringKey {
        switch self {
        case .plain: "기본"
        case .title: "제목"
        case .highlight: "강조"
        case .question: "질문"
        case .memo: "메모"
        case .todo: "할 일"
        }
    }
}
