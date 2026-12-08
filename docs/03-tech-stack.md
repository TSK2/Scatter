# 03. 기술 스택

> **범위 변경 (2026-12-08)**: 1차 개발 대상을 **macOS · iPadOS · iOS** 로 한정한다.
> Windows · Web · Android 는 추후 개발. 이에 따라 크로스플랫폼 웹 기반(Tauri) 대신 **Apple 네이티브**로 전환한다.

## 결론

| 계층 | 선택 | 이유 |
|------|------|------|
| 언어 | **Swift 6** | Apple 플랫폼 표준, 엄격한 동시성 검사 |
| UI | **SwiftUI** (Multiplatform App 타깃 1개) | macOS·iPadOS·iOS를 한 프로젝트·한 코드로 빌드 |
| 텍스트 편집 | `NSTextView` / `UITextView` (Representable 래핑) | 한글 IME, 커서, 서식 처리를 OS에 맡김 |
| 연결선 렌더링 | SwiftUI `Canvas` | 수천 개 선을 뷰 생성 없이 한 번에 그림 |
| 문서 관리 | SwiftUI `DocumentGroup` + `FileDocument` | 열기/저장/최근 파일/iCloud Drive/Files 앱 연동을 OS가 제공 |
| 핵심 로직 | Swift Package **`ScatterCore`** (UI 의존성 0) | 모델·명령·직렬화·기하 계산. 테스트 쉬움, 재사용 가능 |
| 실행 취소 | `UndoManager` | 메뉴·단축키·흔들어서 취소(iOS)까지 기본 지원 |
| 테스트 | Swift Testing (`ScatterCore`), XCUITest (UI) | |
| 외부 의존성 | **없음 (0개 목표)** | |
| 최소 OS | macOS 14 · iOS/iPadOS 17 | `@Observable`, 최신 SwiftUI API 사용 |

## 왜 네이티브로 바꾸나

| 항목 | Tauri 2 (기존안) | **SwiftUI 네이티브** |
|------|-----------------|---------------------|
| 앱 크기 | 3–10MB | **2–5MB** (런타임이 OS에 포함) |
| 메모리 | WebView 프로세스 추가 | 낮음 |
| iPad Pencil / 트랙패드 / 키보드 | 직접 구현 | OS 기본 지원 |
| iCloud Drive · Files 앱 · 공유 시트 | 플러그인 필요 | `DocumentGroup` 으로 기본 제공 |
| 네이티브 느낌 (메뉴, 단축키, 다크 모드) | 흉내 | 그대로 |
| Windows / Web 재사용 | 높음 | 낮음 → 아래 "확장성" 참고 |

Apple 기기만 대상이라면 Tauri의 가장 큰 장점(코드 재사용)이 사라지고, 단점(WebView 오버헤드, 네이티브 기능 연동 비용)만 남는다.

## 확장성 — 나중에 Windows · Web · Android 를 만들 때

코드는 공유하지 않고 **파일 포맷과 동작 명세를 공유**한다.

1. `.scatter` 파일 포맷을 언어 중립 문서([05-data-model](05-data-model.md))와 **JSON Schema** 로 고정
2. `fixtures/` 폴더에 예제 파일 + 기대 결과(로드 후 노트 수, 링크 수 등)를 두고, 모든 플랫폼 구현이 같은 픽스처로 테스트
3. `ScatterCore` 는 순수 로직만 두어, 필요하면 TypeScript로 1:1 포팅 가능한 크기로 유지
4. 후속 플랫폼 후보: Web + Windows → TypeScript(Tauri 2 또는 PWA), Android → Kotlin/Compose 또는 같은 웹 코드

## 쓰지 않는 것

- 서드파티 UI·상태 관리 라이브러리
- Core Data / SwiftData — 문서 기반 앱이라 JSON 파일 하나로 충분
- 서버·계정 — 동기화는 iCloud Drive에 맡김
