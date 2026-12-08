# 04. 아키텍처

## 1. 저장소 구조 (모노레포, pnpm workspace)

```
Scatter/
├─ packages/
│  ├─ core/          # 순수 TypeScript. UI·플랫폼 의존성 0
│  │  ├─ model/      #   Board, Note, Link, Region 타입
│  │  ├─ commands/   #   AddNote, MoveNotes, Connect ... (undo/redo 단위)
│  │  ├─ geometry/   #   좌표 변환, 히트 테스트, 공간 인덱스
│  │  ├─ io/         #   .scatter 직렬화, 마이그레이션, 내보내기
│  │  └─ layout/     #   정렬, 분배, 스택
│  └─ ui/            # Svelte 5 컴포넌트 (Canvas, NoteView, LinkLayer, Toolbar)
├─ apps/
│  ├─ web/           # Vite + PWA. ui + 웹 플랫폼 어댑터
│  └─ native/        # Tauri 2 (src-tauri). ui + 네이티브 플랫폼 어댑터
│                    #   → Windows / macOS / iOS(iPad) / Android 빌드
└─ docs/
```

## 2. 계층

```
┌──────────────────────────────────────────┐
│ apps/web  |  apps/native (Tauri)         │  플랫폼 어댑터 (파일, 메뉴, 공유)
├──────────────────────────────────────────┤
│ packages/ui  (Svelte)                    │  화면, 입력 → Command 발행
├──────────────────────────────────────────┤
│ packages/core                            │  상태, 명령, 기하, 직렬화
└──────────────────────────────────────────┘
```

UI는 `PlatformAdapter` 인터페이스만 알고, 구현은 앱이 주입한다.

```ts
interface PlatformAdapter {
  openFile(): Promise<{ name: string; text: string; handle?: unknown } | null>;
  saveFile(text: string, handle?: unknown): Promise<unknown>;
  exportBlob(name: string, blob: Blob): Promise<void>;
  recentFiles(): Promise<RecentFile[]>;
}
```

## 3. 상태와 Undo/Redo

- 단일 `BoardStore`가 `Board` 객체를 소유.
- 모든 변경은 `Command { do(board), undo(board) }` 로만 수행 → 히스토리 스택에 push.
- 드래그처럼 연속된 변경은 **드래그 종료 시 1개의 명령**으로 합침 (히스토리 폭증 방지).
- 변경 시 `dirty` 플래그 → 1.5초 디바운스 자동 저장.

## 4. 렌더링

- 카메라: `{ x, y, zoom }`. 노트 레이어 전체에 CSS `transform: translate() scale()` 한 번만 적용 → 팬/줌 시 리플로우 없음.
- **뷰포트 컬링**: 화면(+여백 1화면) 안의 노트만 DOM에 마운트. 공간 인덱스는 단순 균일 그리드(셀 512px)로 시작.
- 연결선: 하나의 `<svg>` 레이어, 노트 경계 사각형끼리의 교차점을 계산해 직선/화살표 그림.
- 노트 크기 측정: 텍스트 변경 시에만 `ResizeObserver`로 측정해 모델에 캐시.

## 5. 입력 처리

- Pointer Events 하나로 마우스·펜·터치 통합.
- 제스처 상태 머신: `idle → pressing → (dragNote | dragCanvas | marquee | longPress) → idle`
- 키보드 단축키는 `core/commands` 의 명령 ID에 매핑 (사용자 지정 대비).

## 6. 성능 원칙

- 핫 경로(드래그, 줌)에서 객체 생성 최소화, `requestAnimationFrame` 한 번에 반영
- 무거운 작업(내보내기, 대용량 파일 파싱)은 Web Worker
- 의존성 추가 시 번들 크기 영향 확인 필수 ([08](08-performance-budget.md))
