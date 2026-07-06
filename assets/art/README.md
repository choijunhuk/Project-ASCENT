# 아트(이미지) 에셋 넣는 법

이 게임은 기본적으로 외부 이미지 없이(텍스트 + 도형) 동작하지만, 데이터 모델과
뷰가 **선택적 아트**를 지원한다. 그림을 넣으면 자동으로 표시되고, 없으면 텍스트로
폴백한다.

## 절차

1. PNG/WebP를 `res://assets/art/...` 아래에 둔다. Godot이 자동으로 `Texture2D`로
   임포트한다(`.import` 사이드카 생성).
2. 해당 콘텐츠 `.tres`의 `art_path`에 경로를 적는다. 예:
   ```
   art_path = "res://assets/art/cards/strike.png"
   ```
   `art_path`를 지원하는 리소스: `CardData`, `EnemyData`, `RelicData`, `EventData`.
3. 끝. `CardView`/`EnemyView`가 `ArtUtil.load_texture()`로 로드해
   `TextureRect`에 그린다. 경로가 비었거나 파일이 없으면 조용히 텍스트로 폴백한다
   (`scripts/ui/art_util.gd`).

## 예시 / 플레이스홀더

`tools/gen_placeholder_art.gd`가 절차적으로 원본 아이콘 PNG를 굽는다(일격=붉은
슬래시, 방비=청색 방패, 이빨쥐=실루엣). 실제 아트로 교체할 때 참고용:

```
godot --headless --path . --script res://tools/gen_placeholder_art.gd
```

## 원본 아트 소스 (로컬/비상업)

- 직접 그리기 (Aseprite, Krita 등)
- CC0/퍼블릭 도메인 팩 (예: Kenney.nl)
- 절차적 생성 (`Image` API — 위 생성기 참고)
- AI 생성

권장 규격: 카드 아트 ~96×72, 적 스프라이트 ~96×96, 투명 배경(RGBA).
