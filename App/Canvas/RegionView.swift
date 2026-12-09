import ScatterCore
import SwiftUI

/// 배경 영역 (Scapple의 Background Shape).
struct RegionView: View {
    let region: Region
    var isSelected = false

    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill((Color(hex: region.color) ?? .blue).opacity(0.6))
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.accentColor, lineWidth: 2)
                }
            }
            .overlay(alignment: .topLeading) {
                if let title = region.title {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
            }
    }
}
