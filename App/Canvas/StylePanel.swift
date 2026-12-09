import ScatterCore
import SwiftUI

/// 스타일 패널 (툴바 🎨). 노트를 고르면 노트 스타일, 배경 영역을 고르면 영역 색·제목을 바꾼다.
struct StylePanel: View {
    enum Target {
        case notes(current: NoteStyle, presetName: String?)
        case region(Region)
    }

    static let fills = ["", "#FFF6D5", "#FFE4E1", "#E3F2FD", "#E8F5E9", "#F3E5F5", "#FFF3E0", "#ECEFF1", "#FFFFFF"]
    static let textColors = ["", "#C62828", "#1565C0", "#2E7D32", "#6A1B9A", "#EF6C00"]
    static let regionColors = ["#E8F0FE", "#FFF6D5", "#FFE4E1", "#E8F5E9", "#F3E5F5", "#ECEFF1"]

    let target: Target
    let presets: [String]
    var onOverride: (NoteStyleOverride) -> Void
    var onApplyPreset: (String?) -> Void
    var onSavePreset: (String) -> Void
    var onDeletePreset: (String) -> Void
    var onRegionColor: (String) -> Void
    var onRegionTitle: (String) -> Void
    var onDeleteRegion: () -> Void

    @State private var presetName = ""
    @State private var regionTitle = ""

    var body: some View {
        Form {
            switch target {
            case let .notes(current, presetName):
                noteSections(current, activePreset: presetName)
            case let .region(region):
                regionSections(region)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 300, idealWidth: 320, minHeight: 360)
        .accessibilityIdentifier("panel.style")
    }

    // MARK: - 노트

    @ViewBuilder
    private func noteSections(_ current: NoteStyle, activePreset: String?) -> some View {
        Section("배경색") {
            swatches(Self.fills, selected: current.fill) { onOverride(NoteStyleOverride(fill: $0.isEmpty ? "#00000000" : $0)) }
        }
        Section("글자색") {
            swatches(Self.textColors, selected: current.textColor) { onOverride(NoteStyleOverride(textColor: $0)) }
        }
        Section("모양") {
            Picker("테두리", selection: Binding(
                get: { current.border },
                set: { onOverride(NoteStyleOverride(border: $0)) }
            )) {
                Text("없음").tag(NoteBorder.none)
                Text("사각형").tag(NoteBorder.square)
                Text("둥근 사각형").tag(NoteBorder.rounded)
                Text("구름").tag(NoteBorder.cloud)
            }
            .accessibilityIdentifier("style.border")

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

    private func swatches(_ colors: [String], selected: String, action: @escaping (String) -> Void) -> some View {
        HStack(spacing: 8) {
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
