import ScatterCore
import SwiftUI

/// 배경 영역 (Scapple의 Background Shape).
struct RegionView: View {
    let region: Region

    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill((Color(hex: region.color) ?? .blue).opacity(0.6))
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
