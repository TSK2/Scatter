# 03. 기술 스택

## 결론

| 계층 | 선택 | 이유 |
|------|------|------|
| 앱 셸 | **Tauri 2** (Rust) | OS 내장 WebView 사용 → 설치 파일 수 MB. Windows/macOS/Linux/iOS/Android를 하나의 프로젝트로 빌드 |
| UI | **Svelte 5** + TypeScript | 컴파일러 기반이라 런타임이 매우 작음. 가상 DOM 없음 |
| 빌드 | Vite | 빠른 HMR, 트리 셰이킹 |
| 렌더링 | DOM(노트) + SVG(연결선), 뷰포트 컬링 | 텍스트 편집·IME(한글 입력)·접근성을 브라우저에 맡김 |
| 상태 | 자체 경량 스토어 (Svelte rune) + 명령(Command) 기반 undo/redo | 외부 상태 라이브러리 불필요 |
| 웹 저장소 | File System Access API → 미지원 시 IndexedDB + 다운로드 | 서버 없이 동작 |
| 테스트 | Vitest(코어), Playwright(E2E) | |

## 후보 비교

| 항목 | Tauri 2 | Electron | Flutter | React Native |
|------|---------|----------|---------|--------------|
| 데스크톱 설치 크기 | **~3–10MB** | 80–150MB | 15–30MB | (데스크톱 제한적) |
| 유휴 메모리 | **낮음** (시스템 WebView) | 높음 (Chromium 내장) | 중간 | 중간 |
| Web 지원 | 프런트엔드 그대로 배포 | 프런트엔드 그대로 배포 | 지원하나 번들 큼(CanvasKit) | react-native-web 필요 |
| iPad / 모바일 | 지원 (Tauri 2) | ✗ | 지원 | 지원 |
| 한글 IME / 텍스트 편집 | 브라우저 기본 | 브라우저 기본 | 직접 처리 이슈 잦음 | 네이티브 |
| 학습 비용 | Rust 약간 + 웹 | 웹 | Dart | React |

→ **"가볍게 + 웹까지 같은 코드"** 두 조건을 동시에 만족하는 것은 Tauri 2 + 웹 프런트엔드 조합.

## 주의할 점 (리스크)

- **WebView 차이**: Windows는 WebView2(Chromium), macOS/iOS는 WKWebView(Safari), Android는 Chromium WebView. → Safari 기준으로 CSS/API 호환성 확인, E2E를 WebKit에서도 실행.
- **WebView2 런타임**: Windows 10 일부 환경엔 없을 수 있음 → 설치 프로그램에 bootstrapper 포함.
- **모바일 Tauri 성숙도**: 데스크톱보다 플러그인 생태계가 작음. 파일 열기/공유는 공식 플러그인(`dialog`, `fs`) 범위에서만 사용.
- **Rust 코드는 최소화**: 파일 I/O, 창 메뉴 정도. 핵심 로직은 TypeScript `core` 패키지에 두어 웹과 100% 공유.

## 쓰지 않는 것

- UI 컴포넌트 라이브러리 (용량 증가) → 필요한 컴포넌트만 직접 작성
- Canvas 렌더링 엔진 (Konva, Pixi 등) → 노트 수천 개 미만에서는 DOM+SVG로 충분. 성능 문제 발생 시 연결선만 Canvas로 전환 검토
- CSS 프레임워크 → CSS 변수 기반 직접 작성
