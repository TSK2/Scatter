# 07. 플랫폼 전략

## 1. 1차 대상 (현재 개발 범위)

| 플랫폼 | 최소 버전 | 배포 | 파일 저장 위치 | 순서 |
|--------|----------|------|---------------|:----:|
| **macOS** | 14 Sonoma | GitHub Releases(`.dmg`, 공증) → Mac App Store | 로컬 / iCloud Drive | 1 |
| **iPadOS** | 17 | TestFlight → App Store | Files 앱 / iCloud Drive | 2 |
| **iOS (iPhone)** | 17 | TestFlight → App Store | Files 앱 / iCloud Drive | 3 |

세 플랫폼 모두 Xcode **Multiplatform App 타깃 하나**로 빌드한다.

## 2. 추후 개발 (범위 밖, 확장성만 확보)

| 플랫폼 | 예상 방식 | 지금 해 둘 것 |
|--------|----------|--------------|
| Windows | TypeScript + Tauri 2 | 파일 포맷 JSON Schema, `fixtures/` 공용 테스트 |
| Web | 같은 TypeScript 코드 (PWA) | 〃 |
| Android | Kotlin/Compose 또는 웹 코드 재사용 | 〃 |

원칙: **코드가 아니라 파일 포맷과 동작 명세를 공유한다.** ([03-tech-stack](03-tech-stack.md) "확장성" 참고)

## 3. 플랫폼별 체크 포인트

### macOS
- 메뉴 막대 `Commands` 로 모든 기능에 메뉴 항목 + 단축키 제공
- 여러 창(문서 여러 개 동시), 탭 지원은 `DocumentGroup` 기본 동작 활용
- 개발자 ID 서명 + 공증 없이 배포하면 Gatekeeper 경고 → GitHub 배포 전 공증 필요 (Apple Developer Program 가입 시)

### iPadOS
- Split View / Stage Manager 에서 창 크기 변화 대응
- 하드웨어 키보드 연결 시 macOS와 같은 단축키 (`⌘` 길게 누르면 단축키 목록 표시)
- Apple Pencil: 빈 곳 드래그 = 사각형 선택, 손가락 = 팬
- 트랙패드/마우스 포인터 호버 효과

### iOS (iPhone)
- 좁은 화면: 툴바 하단 배치, 편집 시 키보드 위 서식 바
- 키보드가 노트를 가리지 않도록 편집 중 노트로 자동 스크롤
- 편집보다 **보기 + 빠른 메모 추가**에 초점

## 4. 기기 간 동기화

서버 없이 iCloud Drive 에 맡긴다. `DocumentGroup` 이 iCloud 문서 충돌(다른 기기에서 동시 수정) 시 버전 선택 UI를 제공하므로 v1에서는 별도 병합 로직을 만들지 않는다.

## 5. 개발·테스트 환경

- 개발 기기: MacBook Air (Apple Silicon) + Xcode
- 실기기 테스트: **본인 소유 iPhone · iPad** 를 Mac에 연결해 Xcode에서 직접 빌드·설치
  - 무료 Apple ID 서명은 7일간 유지 → 만료 시 다시 빌드
  - M2(macOS MVP) 단계부터 iPad·iPhone 빌드도 매 마일스톤마다 확인해, 플랫폼 분기 문제를 일찍 발견
- TestFlight·App Store 배포는 Apple Developer Program(유료) 가입 후 진행
