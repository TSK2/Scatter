# 11. 참고 오픈소스 / 자료

> ⚠️ 이 목록은 실시간 검색 없이 작성했다 (2026-12-08 기준, 웹 검색 사용 불가 환경).
> 저장소 주소·라이선스·유지보수 상태는 **반드시 직접 확인**할 것.

## 1. Scapple과 가장 비슷한 것 (자유형 노트 + 연결)

| 프로젝트 | 언어 | 라이선스(확인 필요) | 참고 포인트 |
|----------|------|-------------------|------------|
| **VUE** (Visual Understanding Environment, Tufts 대학) | Java | ECL 2.0 | 자유 배치 개념도(concept map)의 원조격. 노트·연결·그룹 UX 참고. 오래되어 유지보수는 멈춤 |
| **Labyrinth** (GNOME) | Python/GTK | GPL | 트리 강제 없는 자유형 마인드맵. 단순한 인터랙션 참고 |
| **Kinopio** | JavaScript (Vue) | 저장소 라이선스 확인 필요 | "생각의 공간" — 카드 + 연결, 가벼운 UX가 Scapple과 가장 비슷한 웹 앱 |

## 2. 무한 캔버스 / 화이트보드 (인터랙션 설계 참고)

| 프로젝트 | 언어 | 라이선스(확인 필요) | 참고 포인트 |
|----------|------|-------------------|------------|
| **Excalidraw** | TypeScript | MIT | 팬/줌, 다중 선택, 단축키, 화살표 바인딩(도형에 붙는 화살표) 구현 |
| **tldraw** | TypeScript | 자체 라이선스 (상업적 사용 조건 있음) | 무한 캔버스 SDK. 제스처 상태 머신 구조가 깔끔함 |
| **Lorien** | GDScript (Godot) | MIT | 가벼운 무한 캔버스 화이트보드 |
| **draw.io (drawio-desktop)** | JavaScript | Apache 2.0 | 연결선 라우팅, 내보내기(SVG/PDF) |

## 3. 파일 포맷

| 자료 | 라이선스 | 활용 방안 |
|------|---------|----------|
| **JSON Canvas** (jsoncanvas.org, Obsidian 제작) | MIT | 무한 캔버스용 공개 JSON 포맷. 노드(text/file/link/group) + 엣지(화살표, 색상). `.scatter` → JSON Canvas 내보내기/가져오기를 지원하면 Obsidian 등과 호환 → **P2 후보** |
| **OPML** | 공개 규격 | 개요(아웃라인) 내보내기 |

## 4. 마인드맵 (트리 구조 — 차이점 비교용)

| 프로젝트 | 언어 | 라이선스(확인 필요) |
|----------|------|-------------------|
| Freeplane | Java | GPL |
| Minder | Vala | GPL |

## 5. 구현 방침

**외부 코드는 가져오지 않고 직접 구현한다.** 위 프로젝트들은 인터랙션·데이터 구조 설계를 비교하는 용도로만 참고한다.
(아이디어와 동작 방식은 저작권 대상이 아니므로 참고해도 되지만, 코드·아이콘·문구는 복사하지 않는다.)

## 6. 라이선스 주의

- **GPL** 코드는 App Store 배포 앱에 복사해 넣으면 라이선스 충돌 소지가 있음 → **코드는 참고만, 복사 금지**
- MIT / Apache 2.0 코드를 일부 가져올 경우 저작권 고지를 `ACKNOWLEDGEMENTS.md` 에 기록
- Scapple 자체는 상용 소프트웨어 → UI·아이콘·용어를 그대로 베끼지 않고, `.scap` 파일 **가져오기**만 지원 (P2)

## 7. Swift 쪽 참고

- Apple 공식 샘플: SwiftUI `Canvas`, `DocumentGroup`, PencilKit 관련 WWDC 세션·샘플 코드
- Swift 기반 자유형 마인드맵 오픈소스는 잘 알려진 것이 거의 없음 → 직접 검색해 보완할 것
  - GitHub 검색어 예: `swiftui canvas mind map`, `swiftui infinite canvas`, `swift concept map`, `scapple alternative`
