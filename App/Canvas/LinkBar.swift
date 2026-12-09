import ScatterCore
import SwiftUI

/// 연결선 하나를 탭하면 화면 아래에 뜨는 작은 막대: 선 종류 · 굵기 · 화살표 · 곡선 · 색 · 삭제.
/// (사용자 테스트에서 "선 설정이 스타일 패널 맨 아래에 숨어 있다"는 지적을 받아 추가)
struct LinkBar: View {
    let link: BoardLink
    var onChange: (LinkStyleChange) -> Void
    var onDelete: () -> Void
    var onClose: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) { bar }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 1000)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
            .padding(.horizontal, 12)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("linkbar")
    }

    private var bar: some View {
        HStack(spacing: 2) {
            group {
                kindButton(.dotted, "점선", dash: [1, 4])
                kindButton(.dashed, "파선", dash: [6, 4])
                kindButton(.solid, "실선", dash: [])
            }
            divider
            group {
                widthButton(1, "가늘게")
                widthButton(BoardLink.defaultWidth, "보통")
                widthButton(3, "굵게")
            }
            divider
            group {
                arrowButton(.none, "minus", "화살표 없음")
                arrowButton(.forward, "arrow.right", "→ 끝쪽")
                arrowButton(.backward, "arrow.left", "← 시작쪽")
                arrowButton(.both, "arrow.left.and.right", "↔ 양쪽")
            }
            divider
            group {
                Button { onChange(.init(curved: false)) } label: {
                    barLabel("line.diagonal", "직선", on: !link.isCurved)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("linkbar.straight")
                Button { onChange(.init(curved: true)) } label: {
                    barLabel("point.topleft.down.to.point.bottomright.curvepath", "곡선", on: link.isCurved)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("linkbar.curved")
            }
            divider
            Menu {
                ForEach(StylePanel.lineColors, id: \.self) { hex in
                    Button { onChange(.init(color: .some(hex.isEmpty ? nil : hex))) } label: {
                        Text(hex.isEmpty ? "기본 색" : hex)
                    }
                }
            } label: {
                VStack(spacing: 2) {
                    Circle()
                        .fill(Color(hex: link.color ?? "") ?? Color.primary.opacity(0.7))
                        .frame(width: 18, height: 18)
                        .overlay(Circle().stroke(.secondary.opacity(0.5)))
                        .frame(height: 24)
                    Text("색").font(.system(size: 10))
                }
                .frame(width: 46, height: 48)
            }
            .accessibilityIdentifier("linkbar.color")

            divider
            Button(role: .destructive, action: onDelete) {
                barLabel("trash", "선 삭제")
            }
            .accessibilityIdentifier("linkbar.delete")
            Button(action: onClose) {
                barLabel("xmark", "닫기")
            }
            .accessibilityIdentifier("linkbar.close")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
    }

    private func arrowButton(_ arrow: LinkArrow, _ symbol: String, _ title: LocalizedStringKey) -> some View {
        Button { onChange(.init(arrow: arrow)) } label: {
            barLabel(symbol, arrow == .none ? "없음" : title, on: link.arrow == arrow)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier("linkbar.arrow.\(arrow.rawValue)")
    }

    private var divider: some View { Divider().frame(height: 30).padding(.horizontal, 2) }

    private func group<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        HStack(spacing: 0) { content() }
    }

    private func kindButton(_ kind: LinkKind, _ title: LocalizedStringKey, dash: [CGFloat]) -> some View {
        Button { onChange(.init(kind: kind)) } label: {
            VStack(spacing: 2) {
                Path { p in p.move(to: CGPoint(x: 2, y: 12)); p.addLine(to: CGPoint(x: 30, y: 12)) }
                    .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: dash))
                    .frame(width: 32, height: 24)
                Text(title).font(.system(size: 10))
            }
            .frame(width: 46, height: 48)
            .background(link.kind == kind ? Color.accentColor.opacity(0.2) : .clear,
                        in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(link.kind == kind ? .isSelected : [])
        .accessibilityIdentifier("linkbar.kind.\(kind.rawValue)")
    }

    private func widthButton(_ width: Double, _ title: LocalizedStringKey) -> some View {
        Button { onChange(.init(width: width)) } label: {
            VStack(spacing: 2) {
                Capsule().fill(Color.primary).frame(width: 26, height: max(1, width + 0.5)).frame(height: 24)
                Text(title).font(.system(size: 10))
            }
            .frame(width: 46, height: 48)
            .background(abs(link.lineWidth - width) < 0.01 ? Color.accentColor.opacity(0.2) : .clear,
                        in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier("linkbar.width.\(Int(width * 10))")
    }

    private func barLabel(_ systemImage: String, _ title: LocalizedStringKey, on: Bool = false) -> some View {
        VStack(spacing: 2) {
            Image(systemName: systemImage).font(.system(size: 17)).frame(height: 24)
            Text(title).font(.system(size: 10))
        }
        .frame(width: 46, height: 48)
        .background(on ? Color.accentColor.opacity(0.2) : .clear, in: RoundedRectangle(cornerRadius: 10))
        .contentShape(Rectangle())
    }
}

/// 잠깐 떴다 사라지는 알림 (연결됨 · 연결 끊김)
struct ToastView: View {
    let text: LocalizedStringKey
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.callout.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.regularMaterial, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
            .allowsHitTesting(false)
            .accessibilityIdentifier("toast")
    }
}
