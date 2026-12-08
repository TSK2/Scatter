# 04. 아키텍처

## 1. 저장소 구조

```
Scatter/
├─ Scatter.xcodeproj          # Multiplatform App 타깃 1개 (macOS / iOS / iPadOS)
├─ App/
│  ├─ ScatterApp.swift        # DocumentGroup 진입점
│  ├─ Document/               # ScatterDocument: FileDocument
│  ├─ Canvas/                 # CanvasView, NoteView, LinkLayer, SelectionOverlay
│  ├─ Input/                  # 제스처 상태 머신, 키보드 단축키, 포인터/펜 구분
│  ├─ Toolbar/                # 툴바, 노트 스타일 팝오버
│  └─ Platform/               # #if os(macOS) / os(iOS) 분기 코드만 모음
├─ Packages/
│  └─ ScatterCore/            # Swift Package — UI/플랫폼 의존성 없음
│     ├─ Model/               #   Board, Note, Link, Region, NoteStyle (Codable)
│     ├─ Commands/            #   AddNote, MoveNotes, Connect … (undo 단위)
│     ├─ Geometry/            #   좌표 변환, 히트 테스트, 공간 인덱스
│     ├─ IO/                  #   직렬화, 버전 마이그레이션, 무결성 검사
│     ├─ Export/              #   Markdown, OPML (텍스트 기반 내보내기)
│     └─ Layout/              #   정렬, 분배, 스택
├─ fixtures/                  # 예제 .scatter 파일 (모든 플랫폼 공용 테스트)
├─ schema/                    # scatter.schema.json
└─ docs/
```

## 2. 계층

```
┌───────────────────────────────────────────────┐
│ App (SwiftUI)                                 │  화면, 입력 → Command 실행
│   └ Platform: macOS 메뉴 / iOS 제스처 차이      │
├───────────────────────────────────────────────┤
│ ScatterCore (Swift Package)                   │  상태, 명령, 기하, 직렬화
└───────────────────────────────────────────────┘
        ▲ 나중에 다른 플랫폼은 이 층을 포팅 + fixtures 로 검증
```

## 3. 상태와 Undo/Redo

- `ScatterDocument` 가 `Board`(값 타입 struct)를 소유, `@Observable` 뷰모델 `BoardViewModel` 이 화면 상태(선택, 카메라)를 관리
- `FileDocument` 는 문서 바인딩이 바뀔 때마다 **SwiftUI가 실행 취소를 자동 기록**한다 (실기기 진단으로 확인).
  직접 `UndoManager` 에 등록하면 자동 기록과 섞여 실행 취소가 깨진다.
- 그래서 **사용자 동작 1개 = 문서 대입 1번** (`apply(_:_:)`): 보드 복사본을 고친 뒤 한 번만 대입한다.
- 드래그·너비 조절·글자 입력처럼 연속되는 변경은 화면 상태로만 보여 주고, **끝날 때 한 번** 문서에 반영
- 새 노트는 글자를 쓰고 편집을 끝낼 때 문서에 들어간다 (빈 노트는 실행 취소 기록도 남지 않음)
- 편집 입력 칸(UITextView/NSTextView)은 **자기 전용 UndoManager** 를 써서 글자별 기록이 문서 기록에 섞이지 않게 한다
- 저장은 `DocumentGroup` 이 자동 처리 (macOS 자동 저장·버전 관리, iOS 자동 저장)

## 4. 렌더링

- 카메라 `{ offset, zoom }` → 노트 레이어 전체에 `scaleEffect` + `offset` 한 번만 적용
- **뷰포트 컬링**: 화면(+여백) 안 노트만 `ForEach` 로 생성. 공간 인덱스는 균일 그리드(셀 512pt)
- 연결선: SwiftUI `Canvas` 하나에서 모든 선·화살표를 그림 (노트 경계 사각형 교차점 계산)
- 노트 텍스트: 보기 상태는 SwiftUI `Text`, 편집 상태일 때만 `NSTextView`/`UITextView` 로 교체 → 가벼움 유지
- 성능 문제가 생기면 캔버스 전체를 `NSView`/`UIView` + Core Animation 레이어로 교체할 수 있도록 `CanvasView` 인터페이스를 좁게 유지

## 5. 입력 처리

| 입력 | macOS | iPadOS / iOS |
|------|-------|--------------|
| 이동·선택 | 마우스 드래그 | 손가락 드래그 |
| 팬 | 스크롤/트랙패드, Space+드래그 | 한 손가락(빈 곳), 두 손가락 |
| 줌 | ⌘+스크롤, 핀치 | 핀치 |
| 펜 | — | Apple Pencil → 사각형 선택 (`UITouch.type == .pencil`) |
| 단축키 | `.keyboardShortcut`, 메뉴 `Commands` | 하드웨어 키보드 시 동일 |

제스처 상태 머신: `idle → pressing → (dragNote | pan | marquee | longPress) → idle` 을 `ScatterCore` 밖, `App/Input` 에 둔다.

## 6. 성능 원칙

- 드래그 중에는 모델을 직접 바꾸지 않고 **임시 오프셋**만 그린 뒤 종료 시 커밋
- 큰 파일 파싱·내보내기는 백그라운드 `Task`
- 의존성 추가 금지가 기본 — 예외는 문서에 사유 기록 ([08](08-performance-budget.md))
