// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ScatterCore",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
    ],
    products: [
        .library(name: "ScatterCore", targets: ["ScatterCore"]),
    ],
    targets: [
        .target(name: "ScatterCore"),
        // 예제 파일은 저장소 루트의 fixtures/ 를 경로로 읽는다 (다른 플랫폼 구현과 공유).
        .testTarget(name: "ScatterCoreTests", dependencies: ["ScatterCore"]),
    ]
)
