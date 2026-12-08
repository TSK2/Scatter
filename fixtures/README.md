# fixtures

모든 플랫폼 구현이 공유하는 `.scatter` 예제 파일. 새 플랫폼(Windows, Web …)을 만들 때 아래 기대 결과를 똑같이 통과해야 한다.

| 파일 | 노트 | 링크 | 영역 | 기대 결과 |
|------|:---:|:---:|:---:|----------|
| `minimal.scatter` | 0 | 0 | 0 | 필수 항목만 있어도 열림. settings는 기본값 |
| `basic.scatter` | 4 | 3 | 1 | 그대로 열림, 수정 사항 없음 |
| `broken.scatter` | 2 | 1 | 0 | 중복 노트 1, 끊긴 링크 1, 자기 링크 1, 중복 링크 1 제거 |

Swift 테스트: `Packages/ScatterCore/Tests/ScatterCoreTests/CodecTests.swift`
