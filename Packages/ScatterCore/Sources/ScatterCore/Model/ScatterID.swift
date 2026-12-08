/// 노트·링크·영역에 쓰는 짧은 랜덤 ID.
///
/// 파일 병합 시 충돌을 줄이기 위해 순번 대신 10자 랜덤 문자열을 쓴다.
/// (62^10 ≈ 8.4 × 10^17 가지)
public enum ScatterID {
    public static let length = 10

    private static let alphabet = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz")

    public static func make() -> String {
        var generator = SystemRandomNumberGenerator()
        return make(using: &generator)
    }

    public static func make<G: RandomNumberGenerator>(using generator: inout G) -> String {
        String((0..<length).map { _ in alphabet.randomElement(using: &generator)! })
    }
}
