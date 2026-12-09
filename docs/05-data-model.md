# 05. 데이터 모델 & 파일 포맷

## 1. 원칙

- 확장자 `.scatter`, 내용은 **UTF-8 JSON** (사람이 읽고 git diff 가능)
- 최상위에 `version` → 앞으로 포맷이 바뀌어도 마이그레이션 가능
- ID는 짧은 랜덤 문자열(nanoid 10자) — 파일 병합 시 충돌 최소화
- 좌표 단위는 캔버스 픽셀(줌 100% 기준), 정수로 반올림해 저장

## 2. 스키마 (v1)

```ts
interface Board {
  format: "scatter";
  version: 1;
  meta: { title: string; createdAt: string; updatedAt: string };
  settings: { gridSnap: boolean; theme?: "light" | "dark" };
  styles: Record<string, NoteStyle>;      // 스타일 프리셋
  notes: Note[];
  links: Link[];
  regions: Region[];
  assets?: Record<string, ImageAsset>;    // 이미지 노트용 그림 (비어 있으면 생략)
}

interface Note {
  id: string;
  x: number; y: number;                   // 왼쪽 위 기준
  w: number;                               // 줄바꿈 너비 (높이는 렌더 시 계산)
  text: string;                            // 경량 마크업: **굵게** *기울임* ~~취소~~
  style?: string;                          // styles 키
  overrides?: Partial<NoteStyle>;          // 개별 지정
  image?: string;                          // assets 키 (이미지 노트는 text 가 비어도 남는다)
}

interface Link {
  id: string;
  from: string; to: string;                // Note.id
  kind: "dotted" | "dashed" | "solid";
  arrow: "none" | "forward" | "backward" | "both";
  color?: string;                          // 없으면 시스템 기본 회색
  width?: number;                          // 기본 1.5
  curved?: boolean;                        // 기본 false (곡선은 2차 베지어, 조절점 = 중점 + 수직 0.2)
  label?: string;                          // P2
}

interface Region {
  id: string;
  x: number; y: number; w: number; h: number;
  color: string;
  title?: string;
}

interface NoteStyle {
  fill: string; stroke: string; textColor: string;
  border: "none" | "square" | "rounded" | "ellipse" | "cloud" | "sticky" | "dashed";
  fontSize: number;
  align?: "leading" | "center" | "trailing";   // 기본 leading
  borderWidth?: number;                         // 기본 1
}

interface ImageAsset {
  type: "jpeg" | "png";                    // 투명 부분이 있으면 png
  width: number; height: number;           // 픽셀
  data: string;                            // base64 (긴 변 2048px 이하로 줄여 저장)
}
```

## 3. 예시

```json
{
  "format": "scatter",
  "version": 1,
  "meta": { "title": "졸업 프로젝트 아이디어", "createdAt": "2026-12-08T13:00:00Z", "updatedAt": "2026-12-08T13:10:00Z" },
  "settings": { "gridSnap": false },
  "styles": { "title": { "fill": "#fff6d5", "stroke": "#d4a72c", "textColor": "#222", "border": "rounded", "fontSize": 18 } },
  "notes": [
    { "id": "a1b2c3d4e5", "x": 0, "y": 0, "w": 160, "text": "**보안 대시보드**", "style": "title" },
    { "id": "f6g7h8i9j0", "x": 240, "y": 60, "w": 140, "text": "멀티 클라우드 로그 수집" }
  ],
  "links": [
    { "id": "l1", "from": "a1b2c3d4e5", "to": "f6g7h8i9j0", "kind": "dotted", "arrow": "forward" }
  ],
  "regions": []
}
```

## 4. 무결성 규칙 (로드 시 검사)

- `links` 의 `from`/`to` 가 없는 노트를 가리키면 해당 링크 제거
- 같은 쌍(from,to)의 링크는 하나만 허용
- 알 수 없는 필드는 보존 (미래 버전 파일을 열어도 데이터 손실 방지)

## 5. 저장 안전성

- 임시 파일에 쓴 뒤 rename (원자적 저장, 네이티브)
- 저장 직전 버전을 `.scatter.bak` 으로 1개 유지

## 하위 호환

새 항목(`align`, `borderWidth`, 연결선 `color`·`width`·`curved`, `image`, `assets`)은 모두 선택 항목이다.
예전 파일은 그대로 열리고, 쓰지 않은 항목은 저장할 때도 생략된다.
없는 그림을 가리키는 `image` 와 아무 노트도 쓰지 않는 `assets` 항목은 무결성 검사에서 정리된다.
