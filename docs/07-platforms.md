# 07. 플랫폼 전략

| 플랫폼 | 빌드 | 배포 | 파일 저장 위치 | 우선순위 |
|--------|------|------|---------------|:-------:|
| **Web (PWA)** | `apps/web` (Vite) | GitHub Pages | File System Access API (Chrome/Edge), 그 외 IndexedDB + 다운로드 | 1 |
| **Windows** | Tauri 2 → `.msi` / NSIS `.exe` | GitHub Releases, (이후) winget | 로컬 파일 | 1 |
| **macOS** | Tauri 2 → `.dmg` | GitHub Releases | 로컬 파일 / iCloud Drive | 2 |
| **iPad / iPhone** | Tauri 2 iOS 타깃 (Xcode) | TestFlight → App Store | Files 앱(문서 기반 앱), iCloud Drive | 2 |
| **Android** | Tauri 2 Android 타깃 | APK 직접 배포 → Play Store | SAF(Storage Access Framework) | 3 |

## 왜 Web을 먼저 하나

- 빌드·배포가 가장 빠르고, 모든 기기에서 바로 써볼 수 있음
- `core` + `ui` 가 웹에서 완성되면 네이티브 앱은 **셸 + 파일 어댑터만** 추가하면 됨

## 플랫폼별 체크 포인트

### Windows
- WebView2 런타임 없는 환경 대비: 설치 프로그램에 `embedBootstrapper`
- `.scatter` 파일 연결(더블클릭으로 열기) — Tauri `fileAssociations`
- 고DPI(125%/150%) 배율에서 선 굵기 확인

### iPad
- Split View / Stage Manager 창 크기 변화 대응
- 하드웨어 키보드 연결 시 데스크톱 단축키 그대로 동작
- Apple Pencil 입력은 `pointerType === "pen"` 으로 구분
- 개인 개발자 계정 없이 테스트: Xcode로 본인 기기에 직접 설치 (7일 서명)

### Mobile (iPhone / Android)
- 편집보다 **보기 + 빠른 메모 추가**에 초점
- 가상 키보드가 올라올 때 편집 중 노트가 가려지지 않도록 `visualViewport` 기준 스크롤

### Web
- 오프라인 동작: Service Worker로 앱 셸 캐시
- 탭 닫기 전 저장 안 된 변경 경고 (`beforeunload`)

## 기기 간 동기화 (v1 방식)

서버를 두지 않는다. 사용자가 `.scatter` 파일을 iCloud Drive / OneDrive / Google Drive 폴더에 저장하면 OS가 동기화한다.
파일을 열 때 수정 시각을 확인하고, 외부에서 바뀌었으면 "다시 불러오기 / 내 버전 유지" 선택지를 준다.
