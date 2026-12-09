# Scatter

<img src="docs/images/icon.png" width="96" align="right" alt="Scatter 아이콘">

떠오르는 생각을 화면 아무 곳에나 적고, 선으로 잇고, 묶어서 정리하는 **가벼운 아이디어 보드**입니다.
Scapple 에서 영감을 받아 **iPad** 용으로 먼저 만들었습니다. (SwiftUI · Swift 6, Mac 빌드도 됨)

![보드 화면](docs/images/board.png)

## 기능

- **노트**: 빈 곳 두 번 탭으로 바로 쓰기, Tab(다음 노트)으로 연달아 쓰기
- **잇기**: 노트를 다른 노트 위에 놓거나 고리를 끌어 연결. 점선·실선, 굵기, 화살표, 곡선, 색
- **꾸미기**: 빠른 스타일, 모양 7가지, 색·글꼴·정렬, 글자 일부 색, 보드 배경·무늬
- **정리**: 다중 선택, 정렬·분배·격자, 배경 영역으로 묶기, 검색
- **이미지**: 사진·파일·붙여넣기·끌어놓기
- **내보내기**: PNG · SVG · PDF · 목차(Markdown / OPML)
- **파일**: `.scatter` (읽을 수 있는 JSON), iCloud Drive, 문서 목록 미리보기

| 연결선 설정 | 목차 미리보기 | 문서 목록 |
|:---:|:---:|:---:|
| ![](docs/images/link-bar.png) | ![](docs/images/outline.png) | ![](docs/images/browser.png) |

## 직접 빌드해서 설치하기

앱스토어에는 아직 없습니다. Mac, **Xcode 26+**, iPadOS 17+ 아이패드, Apple ID(무료 가능)가 필요합니다.

1. `git clone https://github.com/TSK2/Scatter.git`
2. `Config/Signing.local.xcconfig` 를 만들고 내 값을 적습니다. (git 에 올라가지 않음)
   ```
   DEVELOPMENT_TEAM = 내팀ID              // Xcode → Settings → Accounts
   SCATTER_BUNDLE_PREFIX = com.내아이디
   ```
3. `Scatter.xcodeproj` 를 열고 아이패드를 골라 ▶︎ 실행
4. 아이패드에서 설정 → 일반 → VPN 및 기기 관리 → "신뢰", 개발자 모드 켜기

> 무료 Apple ID 로 설치하면 7일 뒤 다시 실행(▶︎)해야 합니다. 문서는 그대로 남습니다.

## 개발

```bash
cd Packages/ScatterCore && swift test     # 핵심 로직 테스트
xcodebuild -project Scatter.xcodeproj -scheme Scatter -destination 'platform=macOS' build
```

```
App/                  SwiftUI 앱 (캔버스, 문서, 내보내기, 플랫폼별 코드)
Packages/ScatterCore  UI 없는 핵심 로직 — 모델, 파일 입출력, 편집, 내보내기
ThumbnailExtension/   문서 목록 미리보기 (Quick Look 썸네일)
UITests/              실기기 UI 테스트
schema/, fixtures/    .scatter JSON Schema 와 예제 파일
```

- 사용자 동작 하나 = 문서 대입 한 번 → SwiftUI 실행 취소와 자연스럽게 맞물림
- 드래그·입력 중에는 화면 상태만 바꾸고 끝날 때 한 번 반영, 화면 밖 노트는 그리지 않음
- 파일 형식: [docs/file-format.md](docs/file-format.md)

## 계획

- iPhone 화면 맞추기, 앱스토어 배포
- 같은 `.scatter` 형식으로 Windows · Web 확장
