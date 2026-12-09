import CoreTransferable
import ImageIO
import ScatterCore
import UniformTypeIdentifiers

/// 사진·파일·붙여넣기·끌어놓기로 들어온 이미지를 보드에 넣을 수 있는 크기로 줄인다.
/// 긴 변 2048px 이하, 투명한 부분이 있으면 PNG, 아니면 JPEG(품질 0.85).
enum ImageImport {
    static let maxPixel = 2048

    static func makeAsset(from data: Data) -> ImageAsset? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true, // 사진 회전 정보 반영
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }

        let hasAlpha = ![.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo)
        let type: UTType = hasAlpha ? .png : .jpeg
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, type.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, image, hasAlpha ? nil : [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return ImageAsset(type: hasAlpha ? "png" : "jpeg", width: image.width, height: image.height, data: out as Data)
    }
}

/// 다른 앱에서 끌어다 놓은 이미지
struct DroppedImage: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { DroppedImage(data: $0) }
    }
}
