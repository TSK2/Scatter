# Scatter

> 떠오르는 생각을 화면 아무 곳에나 적고, 선으로 잇고, 묶어서 정리하는 **초경량 자유형 마인드맵 / 아이디어 보드**.
> macOS 유료 앱 Scapple에서 영감을 받아, **Mac · iPad · iPhone** 에서 같은 파일을 이어서 편집할 수 있도록 만든다.
> (Windows · Web · Android 는 추후 개발 예정)

## 핵심 가치

1. **가볍다** — Swift/SwiftUI 네이티브, 앱 크기 8MB 이하, 서드파티 의존성 0개
2. **자유롭다** — 정해진 트리 구조 없이 캔버스 어디든 더블클릭 → 바로 메모
3. **어디서나 같다** — 하나의 Xcode 프로젝트, 하나의 파일 포맷(`.scatter`), iCloud Drive 동기화

## 지원 플랫폼

| 플랫폼 | 상태 |
|--------|------|
| macOS 14+ | 🛠 1차 개발 |
| iPadOS 17+ | 🛠 1차 개발 |
| iOS 17+ | 🛠 1차 개발 |
| Windows · Web · Android | 🔜 추후 (파일 포맷 공유로 확장) |

## 문서

| # | 문서 | 내용 |
|---|------|------|
| 01 | [개요](docs/01-overview.md) | 배경, Scapple 분석, 목표/비목표 |
| 02 | [기능 명세](docs/02-features.md) | MVP / v1 / 이후 기능 |
| 03 | [기술 스택](docs/03-tech-stack.md) | Swift 6 + SwiftUI 선정 근거, 확장성 전략 |
| 04 | [아키텍처](docs/04-architecture.md) | 모듈 구조, 렌더링, 상태 관리 |
| 05 | [데이터 모델](docs/05-data-model.md) | `.scatter` 파일 포맷 |
| 06 | [UI / UX](docs/06-ui-ux.md) | 마우스·키보드·터치 인터랙션 |
| 07 | [플랫폼 전략](docs/07-platforms.md) | macOS / iPadOS / iOS 우선, 이후 확장 |
| 08 | [성능 예산](docs/08-performance-budget.md) | 크기·속도·메모리 목표와 측정법 |
| 09 | [로드맵](docs/09-roadmap.md) | 마일스톤과 일정 |
| 10 | [Git 규칙](docs/10-git-convention.md) | 브랜치·커밋 컨벤션 |
| 11 | [참고 자료](docs/11-references.md) | 참고 오픈소스, 파일 포맷, 라이선스 주의 |

## 빌드

요구 사항: Xcode 16 이상 (개발: Xcode 26.3)

```bash
# 핵심 로직 테스트
cd Packages/ScatterCore && swift test

# 앱 빌드 (macOS)
xcodebuild -project Scatter.xcodeproj -scheme Scatter -destination 'platform=macOS' build
```

iPhone / iPad 실기기: `Scatter.xcodeproj` 를 Xcode로 열고 → Signing & Capabilities 에서 Team(본인 Apple ID) 선택 → 기기 연결 후 ▶︎ 실행.

## 폴더 구조

```
App/                 SwiftUI 앱 (macOS · iPadOS · iOS 공용)
Config/Info.plist    .scatter 문서 타입 등록
Packages/ScatterCore 플랫폼 독립 핵심 로직 (모델, 파일 입출력, 기하)
fixtures/            모든 플랫폼 공용 예제 파일
schema/              .scatter JSON Schema
docs/                기획 문서
```

## 상태

🛠 M1 프로젝트 뼈대 완료 — 보드 보기, 팬/줌 (2026-12)
