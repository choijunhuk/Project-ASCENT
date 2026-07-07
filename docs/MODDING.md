# 모드 만들기

Project ASCENT은 콘텐츠가 전부 데이터(`.tres`)라 코드 없이 모드를 만들 수 있다.
모드는 게임 시작 시 자동으로 로드되어 기본 콘텐츠에 **추가**되거나, 같은 id 를 쓰면
기본 콘텐츠를 **덮어쓴다**.

## 설치 위치

게임은 시작할 때 아래 두 루트를 스캔한다(`autoload/database.gd`의 `MOD_ROOTS`):

- `user://mods/` — 사용자 설치 모드. 실제 경로:
  - Linux: `~/.local/share/godot/app_userdata/Project ASCENT/mods/`
  - Windows: `%APPDATA%\Godot\app_userdata\Project ASCENT\mods\`
- `res://mods/` — 게임에 동봉하는 모드(선택).

각 모드는 **하나의 폴더**이고, 그 안에 카테고리별 하위 폴더를 둔다.

## 폴더 구조

```
user://mods/
  my_cool_mod/
    mod.json            # (선택) 메타데이터 — 로더는 무시, 문서용
    cards/*.tres        # CardData
    relics/*.tres       # RelicData
    enemies/*.tres      # EnemyData
    events/*.tres       # EventData
    statuses/*.tres     # StatusData
    characters/*.tres   # CharacterData
    balance/*.tres      # 밸런스 설정 (같은 id로 기본값 덮어쓰기)
```

없는 카테고리 폴더는 생략해도 된다.

## 규칙

- 각 `.tres`의 `id`가 고유하면 **추가**, 기본 콘텐츠와 같으면 **덮어쓴다**(모드
  우선). 예: `id = &"battle_config"` 로 밸런스를 통째로 교체 가능.
- 새 콘텐츠는 새 `id`(예: `mod_` 접두사 권장)를 쓰면 충돌이 없다.
- 카드/유물은 기존 `EffectData`(피해·방어·드로우·상태부여·힘/민첩·회복 등)와
  상태이상 id(`st_might`/`st_burn`/`st_toxin` …)를 그대로 조합한다. 새 메커니즘은
  코드가 필요하다.
- 사용자 모드는 임의 스크립트 실행을 허용하지 않는다. 적 AI의 `SCRIPTED/script_path`는
  내장 보스 스크립트(`res://scripts/enemies/bosses/`)에만 사용된다.
- 아트를 넣으려면 `art_path`에 텍스처 경로를 지정한다([../assets/art/README.md](../assets/art/README.md)).

## 예시 모드

`mods_examples/example_ember_pack/`에 카드 1종("잉걸 단검")과 유물 1종
("불사조 깃털") 예시가 있다. 이 폴더를 `user://mods/`로 복사하면 활성화된다.
(`mods_examples/`는 자동 로드되지 않는 템플릿이라 기본 게임을 깨끗이 유지한다.)

예시를 코드로 다시 생성하려면:

```bash
godot --headless --path . --script res://tools/gen_example_mod.gd
```

## 확인

로드된 모드는 실행 로그에 `모드 로드: <이름>`으로 찍히고,
`Database.loaded_mods()`로 목록을 얻을 수 있다.
