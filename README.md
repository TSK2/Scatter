# Scatter

<img src="docs/icons/icon-3-constellation.png" width="96" align="right" alt="Scatter 아이콘">

> 떠오르는 생각을 화면 아무 곳에나 적고, 선으로 잇고, 묶어서 정리하는 **가벼운 아이디어 보드**.
> 맥 유료 앱 Scapple 에서 영감을 받아 **iPad** 용으로 먼저 만들었습니다. (Mac 빌드도 됨, iPhone 은 추후)

![아이패드 화면](docs/screenshots/03-빠른-스타일-적용.png)

## 할 수 있는 것

- **노트**: 빈 곳 두 번 탭(또는 길게 누르기·"새 노트")으로 바로 쓰기, 키보드 막대 "다음 노트"(Tab)로 연달아 쓰기
- **잇기**: 노트를 다른 노트 위에 놓기 / 파란 고리 끌기 / "선 긋기"·애플 펜슬로 선 긋기 → 빈 곳에 놓으면 연결된 새 노트
- **선 꾸미기**: 선을 누르면 연결선 막대 — 점선·파선·실선, 굵기, 화살표 방향, 곡선, 색
- **노트 꾸미기**: 빠른 스타일(제목·강조·질문·메모·할 일), 모양 7가지, 색(직접 고르기 포함), 글꼴, 정렬, 굵게·기울임·취소선, 글자 일부에 색
- **보드 꾸미기**: 배경색, 점·격자·줄 무늬
- **정리**: 여러 개 선택, 정렬·분배·쌓기·격자, 배경 영역으로 묶기, 검색
- **이미지**: 사진·파일·붙여넣기·끌어놓기
- **내보내기**: PNG · SVG · PDF · 목차(Markdown/OPML — 배경 영역이 장이 됨)
- **파일**: `.scatter` (사람이 읽을 수 있는 JSON), iCloud Drive·파일 앱, 문서 목록에서 보드 미리보기

## 내 아이패드에 설치하기 (직접 빌드)

앱스토어에는 아직 없습니다. 맥과 Xcode 가 있으면 무료 Apple ID 로 직접 빌드해 설치할 수 있습니다.

준비물: Mac, **Xcode 26** 이상, iPadOS 17 이상 아이패드, USB 케이블, Apple ID

1. 내려받기
   ```bash
   git clone https://github.com/TSK2/Scatter.git
   cd Scatter
   ```
2. 서명 설정: `Config/Signing.local.xcconfig` 파일을 만들고 두 줄을 적습니다.
   ```
   DEVELOPMENT_TEAM = 내팀ID
   SCATTER_BUNDLE_PREFIX = com.내아이디
   ```
   - 팀 ID: Xcode → Settings → Accounts 에서 Apple ID 를 추가하고 팀을 고르면 보이는 10자리 (무료 "Personal Team" 도 됨)
   - `com.내아이디`: 다른 사람과 겹치지 않는 아무 이름 (예: `com.hong`)
3. `Scatter.xcodeproj` 를 Xcode 로 열고, 아이패드를 연결한 뒤 위쪽 기기 목록에서 내 아이패드를 고르고 ▶︎ 실행
4. 아이패드에서 처음 한 번: 설정 → 일반 → VPN 및 기기 관리 → 내 Apple ID → "신뢰"
   (설정 → 개인정보 보호 및 보안 → 개발자 모드도 켜야 합니다)

> 무료 Apple ID 로 설치한 앱은 **7일** 뒤 실행이 안 됩니다. 그때 다시 ▶︎ 실행하면 됩니다. (문서는 그대로 남습니다)
> 문서 목록 미리보기가 글자로 보이면 아이패드를 한 번 껐다 켜 주세요.

## 개발

```bash
# 핵심 로직 테스트 (95개)
cd Packages/ScatterCore && swift test

# 맥 빌드
xcodebuild -project Scatter.xcodeproj -scheme Scatter -destination 'platform=macOS' build

# 아이패드 실기기 UI 테스트 (기기 ID 는 xcrun devicectl list devices)
xcodebuild test -project Scatter.xcodeproj -scheme Scatter -destination 'id=<기기 ID>' -only-testing:ScatterUITests
```

## 폴더 구조

```
App/                  SwiftUI 앱 (iPad 우선, Mac 도 빌드됨)
ThumbnailExtension/   문서 목록 미리보기 (Quick Look 썸네일 확장)
Packages/ScatterCore  플랫폼 독립 핵심 로직 (모델, 파일 입출력, 편집, 내보내기)
UITests/              아이패드 실기기 UI 테스트 · 화면 투어
Config/               Info.plist, 서명 설정
schema/               .scatter JSON Schema
fixtures/             예제 파일
docs/                 기획·설계 문서, 사용자 테스트, 스크린샷, 아이콘
```

## 문서

| # | 문서 | 내용 |
|---|------|------|
| 01 | [개요](docs/01-overview.md) | 배경, Scapple 분석, 목표/비목표 |
| 02 | [기능 명세](docs/02-features.md) | 기능 목록 |
| 03 | [기술 스택](docs/03-tech-stack.md) | Swift 6 + SwiftUI 선정 근거 |
| 04 | [아키텍처](docs/04-architecture.md) | 모듈 구조, 렌더링, 상태 관리 |
| 05 | [데이터 모델](docs/05-data-model.md) | `.scatter` 파일 포맷 |
| 06 | [UI / UX](docs/06-ui-ux.md) | 마우스·키보드·터치 조작 |
| 07 | [플랫폼 전략](docs/07-platforms.md) | iPad 우선, 이후 확장 |
| 08 | [성능 예산](docs/08-performance-budget.md) | 크기·속도·메모리 목표 |
| 09 | [로드맵](docs/09-roadmap.md) | 마일스톤 |
| 10 | [Git 규칙](docs/10-git-convention.md) | 브랜치·커밋 규칙 |
| 11 | [참고 자료](docs/11-references.md) | 참고 오픈소스, 라이선스 |
| 12 | [1차 사용자 테스트](docs/12-user-test-1.md) | 철수·미영·짱구 피드백과 반영 |
| 13 | [2차 사용자 테스트](docs/13-user-test-2.md) | 개선 확인과 남은 과제 |

## 상태

- ✅ iPad: 노트·연결·스타일·이미지·영역·검색·내보내기·미리보기 (실기기 UI 테스트 44개 통과)
- 🔜 iPhone 화면 맞추기, 앱스토어 배포
- 🔜 Windows · Web · Android (같은 `.scatter` 파일 형식으로 확장)
