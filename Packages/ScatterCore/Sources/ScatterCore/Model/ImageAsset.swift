import Foundation

/// 보드에 들어간 이미지. `.scatter` 파일 안에 base64 로 함께 저장한다.
/// (앱은 넣을 때 긴 변 2048px 이하 JPEG/PNG 로 줄여서 파일이 커지지 않게 한다)
public struct ImageAsset: Codable, Equatable, Hashable, Sendable {
    /// "jpeg" 또는 "png"
    public var type: String
    public var width: Int
    public var height: Int
    public var data: Data

    public init(type: String, width: Int, height: Int, data: Data) {
        self.type = type
        self.width = width
        self.height = height
        self.data = data
    }

    /// 높이 / 너비
    public var aspect: Double {
        width > 0 ? Double(height) / Double(width) : 1
    }

    public var mimeType: String { type == "png" ? "image/png" : "image/jpeg" }
}
