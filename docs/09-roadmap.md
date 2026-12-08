# 09. 로드맵

> 1차 범위: **macOS → iPadOS → iOS**. Windows · Web · Android 는 v1.0 이후.
> 졸업 프로젝트·학기 일정과 병행하는 개인 개발 기준의 대략적인 일정.

## M0. 기획 (2026-12 2주차) ✅ 진행 중
- [x] 컨셉·목표 정의
- [x] 기능 명세, 데이터 모델
- [x] 범위를 Apple 플랫폼으로 축소, 기술 스택 Swift/SwiftUI 로 확정
- [ ] 참고 오픈소스 조사 마무리 ([11-references](11-references.md))
- [ ] 와이어프레임

## M1. 프로젝트 뼈대 (2026-12 3~4주차)
- [x] Xcode Multiplatform App + `ScatterCore` Swift Package
- [x] `Board` 모델 Codable + 무결성 검사 + 단위 테스트 (27개)
- [x] `fixtures/` 예제 파일, `schema/scatter.schema.json`
- [ ] GitHub Actions: macOS 러너에서 빌드 + 테스트 (ci.yml 작성 완료, `.github/workflows/` 에 직접 추가 필요)
- [x] 보드 보기 화면 (보기 전용) + 팬/핀치 줌/전체 보기 — M2 일부 선반영

## M2. macOS MVP (2027-01)
- [ ] 무한 캔버스 팬/줌 (C-1~3)
- [ ] 노트 생성·편집·이동·다중 선택 (N-1~4)
- [ ] 연결 (L-1~4), Undo/Redo (O-4)
- [ ] `DocumentGroup` 열기/저장/자동 저장, PNG 내보내기 (F-1~3)
- [ ] 다크 모드, 메뉴·단축키
- [ ] **v0.1.0** — 본인 사용 + 지인 배포

## M3. iPad (2027-02)
- [ ] 터치 제스처 상태 머신, 길게 눌러 노트 생성
- [ ] Apple Pencil 선택, 하드웨어 키보드 단축키
- [ ] Split View / Stage Manager 대응
- [ ] **v0.2.0** — 실기기 테스트

## M4. v1.0 기능 완성 (2027-03 ~ 04)
- [ ] 스타일·프리셋, 정렬/스택, 배경 영역, 검색 (P1 전부)
- [ ] PDF / Markdown / OPML 내보내기
- [ ] 한국어/영어

## M5. iPhone + 배포 (2027-05 ~ 06)
- [ ] 좁은 화면 레이아웃, 빠른 메모 추가
- [ ] TestFlight → App Store / Mac App Store
- [ ] **v1.0.0**, 블로그 회고 글

## 이후
- P2 기능: 이미지 노트, 연결 라벨, 미니맵, Scapple 파일 가져오기, JSON Canvas 호환
- 플랫폼 확장: Web → Windows → Android ([07-platforms](07-platforms.md))
