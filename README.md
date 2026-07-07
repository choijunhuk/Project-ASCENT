# Project ASCENT

**Godot 4 기반 오리지널 턴제 덱빌딩 로그라이크.** 검투사가 탑을 오르며 카드 덱을
쌓고, 유물을 모으고, 4개 층의 보스를 넘어 정점에 도달하는 싱글플레이 게임이다.
(작업용 코드네임 — 게임명은 추후 변경 가능. 로컬·비상업 프로젝트로 모든 콘텐츠는
오리지널이다.)

전체 설계는 [DESIGN.md](DESIGN.md), 밸런스 노트는 [docs/BALANCE.md](docs/BALANCE.md),
앞으로의 확장 아이디어는 [docs/ROADMAP.md](docs/ROADMAP.md) 참조.

---

## 스크린샷

| 메인 메뉴 | 노드 맵 |
|---|---|
| ![메인 메뉴](docs/screenshots/main_menu.png) | ![노드 맵](docs/screenshots/run_map.png) |
| **캐릭터 선택 (승천·시드)** | **전투** |
| ![캐릭터 선택](docs/screenshots/character_select.png) | ![전투](docs/screenshots/battle.png) |

> 스크린샷은 코드로 실제 렌더해 자동 생성한다:
> `tools/capture_screens.sh`
>
> `--headless`는 테스트/서버용 display driver라 PNG 캡처용 viewport texture를 제공하지
> 않는다. macOS에서는 실제 창 렌더러를, Linux CI에서는 `xvfb-run`을 사용한다.
> GUI 세션이 막힌 샌드박스에서는 `CAPTURE_TIMEOUT_SECONDS` 이후 명확히 실패한다.

---

## 특징

- **한 판이 완결되는 로그라이크 런**: 캐릭터 선택 → 노드 맵을 따라 전투·이벤트·상점·
  휴식을 거치며 덱·유물·골드를 쌓고 → 4개 층(Act)의 보스를 차례로 넘어 최종 보스
  "원초의 불꽃"을 처치하면 승리. 체력이 0이 되면 패배.
- **덱빌딩**: 전투 승리마다 카드 3택 1로 덱을 키운다. 공격/스킬/파워 3계열,
  소멸·휘발·보존 속성, 상태이상(완력·민첩·맹독·화상·노출·쇠약·무기력) 조합.
- **유물 시스템**: 획득 순서대로 전투 타이밍에 자동 발동(전투 시작 완력, 처치 시
  드로우, 방어도 보정 등). 30종.
- **절차적 맵**: 시드 결정적 노드 그래프. 같은 시드는 같은 맵·전투를 재현한다.
- **승천(Ascension) 난이도**: 0~20 레벨. 올릴수록 적이 강해지고 시작 체력이 준다.
- **메타 진행**: 런 결과가 영구 프로필에 누적된다. 총 런/승률·캐릭터별 최고 승천·
  최근 런 기록을 "기록" 화면에서 열람.
- **일일/커스텀 시드 도전**: 시드를 직접 입력하거나 "오늘의 도전"으로 날짜 파생
  시드를 받아 같은 조건의 런을 즐긴다.
- **절차적 오디오**: 외부 에셋 없이 톤 베이킹으로 SFX를 생성. 아트도 `art_path`만
  지정하면 스프라이트로 표시(없으면 텍스트 폴백).
- **테스트 우선**: 순수 로직 계층이 씬 트리 없이 단위 테스트된다. 현재
  `tests/unit/test_*.gd` 33파일, `test_` 케이스 231개를 자체 러너로 실행하며,
  정확한 검증 수는 러너 출력이 기준이다. PR마다 CI로 자동 실행.

### 콘텐츠 규모

| 카드 | 적 | 유물 | 물약 | 캐릭터 | 이벤트 | 상태이상 | 층(Act) |
|---|---|---|---|---|---|---|---|
| 87 | 26 | 30 | 6 | 5 | 11 | 7 | 4 |

플레이어블 캐릭터: **수습 검투사**(균형)·**철벽 수문장**(방어/반격)·**독칼 밀정**
(독/상태이상)·**불꽃 검객**(화상/연속 공격)·**피의 광전사**(체력 소모·회복 공세).

---

## 요구 사항

- **Godot 4.3+** (개발/CI 기준: 4.5.2-stable). 추가 의존성·플러그인 없음.
- CLI 실행 파일 이름은 기본적으로 `godot`을 기대한다. `godot4`를 쓰는 환경은
  `GODOT=godot4`로 스크립트를 실행하면 된다.

### Godot CLI 설치/연결

macOS(Homebrew) 기준:

```bash
brew install --cask godot
godot --version
```

`godot4` 명령도 같이 쓰고 싶다면 같은 실행 파일을 별칭으로 연결한다.

```bash
mkdir -p "$HOME/.local/bin"
ln -sf /Applications/Godot.app/Contents/MacOS/Godot "$HOME/.local/bin/godot"
ln -sf /Applications/Godot.app/Contents/MacOS/Godot "$HOME/.local/bin/godot4"
export PATH="$HOME/.local/bin:$PATH"
godot4 --version
```

Homebrew가 아닌 ZIP/DMG로 받은 경우에도 `Godot.app/Contents/MacOS/Godot`을 위처럼
`godot`/`godot4`로 연결하면 테스트와 빌드 스크립트가 그대로 동작한다.

## 실행

```bash
godot --path .                 # 에디터 없이 바로 실행
xvfb-run -a godot --path .     # 헤드리스 환경에서 렌더 확인
```

## 플레이 방법

1. **새 게임 → 캐릭터 선택**. 여기서 **승천 레벨**(−/+)과 **시드**(직접 입력 또는
   "오늘의 도전")를 정하고 **모험 시작**.
2. **노드 맵**: 하단의 밝은 시작 노드부터 클릭해 위로 올라간다. 전투/정예/보스는
   전투로, `?`는 이벤트, 상점·휴식은 각 화면으로 라우팅된다.
3. **전투**: 손패의 카드를 **클릭**해 사용. 대상 지정 카드(공격 등)는 카드 클릭 후
   **적을 클릭**(같은 카드 재클릭 = 취소). 방어·드로우 등 비대상 카드는 즉시 발동.
   에너지(기본 3)를 쓰고 **턴 종료**로 적 턴 진행. 우측 하단 **뽑기/버림/소멸**
   버튼으로 각 더미를 열람한다.
4. **보상**: 전투 승리 시 골드 + 카드 3택 1(엘리트·보스는 유물). 덱·유물·골드가
   누적된다.
5. **진행/저장**: 노드를 마칠 때마다 자동 저장. 보스를 넘으면 다음 층으로, 마지막
   층 보스를 잡으면 런 승리. 종료 후 메뉴 **이어하기**로 복귀.
6. **기록**: 메인 메뉴 "기록"에서 통계·최고 승천·최근 런 확인.
7. **디버그**: 개발 빌드에서 **F1** → 디버그 패널(골드/회복/카드·유물 추가, 전투
   즉시 승리, 시드 표시).

---

## 아키텍처

핵심 설계 원칙(설계 문서의 하드 제약)은 **"게임 로직과 표시(UI)의 완전 분리"**다.

- **표시(scenes/)** 는 게임 규칙을 갖지 않는다. 클릭을 시그널로 올리고 상태를 그린다.
- **로직(scripts/)** 은 전부 `RefCounted` 순수 클래스 — 씬 트리 없이 인스턴스화·
  테스트된다. `BattleEngine`, `DamageCalculator`, `MapGenerator`, `RewardGenerator`,
  `RelicManager`, `EventResolver`, `ShopGenerator` 등.
- **데이터(data/)** — 카드·적·유물·이벤트·상태이상·밸런스가 전부 `.tres` 리소스다.
  콘텐츠 추가 = 데이터 추가(코드 변경 없음). 카드별 `if` 분기 대신 **효과 합성**
  (`EffectData` 18종을 조합)으로 동작한다.
- **결정성**: 모든 난수는 `RNGService`의 이름 붙은 시드 스트림을 거친다(직접 `randi()`
  금지). 저장은 콘텐츠를 id로만 기록하고 맵은 (시드, 층)으로 재생성 → 재현·라운드트립
  보장.
- **매직 넘버 금지**: 로직의 수치는 `data/balance/`의 설정 리소스에서만 읽는다.

### 디렉터리

| 경로 | 내용 |
|---|---|
| `autoload/` | 전역 싱글톤 7종: `EventBus`(시그널 허브), `Database`(콘텐츠 로더), `GameManager`, `RunManager`(런 수명주기), `SceneLoader`(화면 전환), `AudioManager`(절차적 SFX), `SaveManager`(저장/프로필/설정) |
| `scenes/` | 화면·뷰 — 표시 전용. 게임 로직 금지 |
| `scripts/` | 순수 로직 (전투/맵/보상/유물/효과/적 AI/코어) |
| `resources/` | 커스텀 `Resource` 클래스 정의 |
| `data/` | 콘텐츠 `.tres` (cards/enemies/relics/events/statuses/characters/balance) |
| `assets/art/` | 선택적 아트(스프라이트). 넣는 법은 [assets/art/README.md](assets/art/README.md) |
| `tests/` | 자체 경량 러너 + 단위 테스트 33파일 |
| `tools/` | 콘텐츠 생성기·빌드·시뮬·스크린샷 스크립트 |

### 주요 시스템

- **BattleEngine** — 상태 머신(IDLE→PLAYER_TURN⇄ENEMY_TURN→WON/LOST). 카드 사용/
  효과 해결/상태이상 틱/승패 판정. `run_state`가 있으면 런 덱을, 없으면 캐릭터 시작
  덱을 쓴다.
- **효과 합성** — `EffectData`(피해/방어/드로우/에너지/상태부여/힘·민첩/회복 등 18종)를
  카드·적 행동·유물·상태이상이 공유한다. `EffectResolver`가 큐로 해결.
- **DamageCalculator** — 힘 보정 → 공격자 배수 → 방어자 배수 → 유물 보정 → 바닥값의
  결정적 파이프라인.
- **적 AI** — `IntentSelector` 5종(고정 순서/가중 랜덤/조건/페이즈/스크립트) + 의도
  사전 계산.
- **맵/진행** — `MapGenerator`(시드 결정적, 보스 도달 보장) + 층 전진(`advance_act`).
  적은 `min_act/max_act`로 층에 스코핑된다.
- **저장/메타** — 런 저장(`run_save.json`), 영구 프로필(`profile.json`), 설정
  (`settings.json`). 전부 `SaveManager` 경유.

---

## 테스트

자체 경량 러너(`tests/test_runner.gd`, `SceneTree` 상속)를 쓴다. GUT 미사용
(설계 문서 변경 기록 참조). 실패 시 종료 코드 1을 반환해 CI가 회귀를 잡는다.

```bash
godot --headless --path . --import                             # 최초 1회 (리소스 임포트)
godot --headless --path . --script res://tests/test_runner.gd  # 전체 테스트
```

현재 정적 테스트 표면은 `tests/unit/test_*.gd` 33파일 / `test_` 케이스 231개다.
통과 여부와 검증(assert) 수는 Godot 4 헤드리스 러너 출력이 기준이다. UI는 헤드리스
스모크 + 실제 렌더러(macOS 창 또는 Xvfb) 스크린샷으로 육안 확인한다.

로컬 변경 전후의 기본 검증 순서:

```bash
git diff --check
bash -n tools/build_demo.sh tools/build_standalone.sh
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd
tools/build_demo.sh
```

### CI

`.github/workflows/ci.yml` — PR·`main` push마다 Godot를 내려받아 캐시 → 임포트 →
단위 테스트 → 데모 빌드(PCK 내보내기 + 부팅 스모크) → 데모 zip 아티팩트 업로드.

---

## 데모 빌드·배포

배포 산출물은 커밋하지 않는다(`build/`, `dist/`는 `.gitignore`). 아래 스크립트가
PCK를 굽고 **부팅 스모크 테스트**까지 수행한 뒤 itch.io 업로드용 zip을 만든다.

```bash
tools/build_demo.sh          # build/project-ascent.pck + dist/project-ascent-<버전>.zip
```

빌드된 데모는 엔진 실행 파일만 있으면 클린 머신에서 바로 돈다:

```bash
godot --main-pack build/project-ascent.pck              # 데모 실행
xvfb-run -a godot --main-pack build/project-ascent.pck  # 헤드리스 렌더 확인
```

> **템플릿 없이 빌드**: 정식 단독 실행 파일(`.x86_64`/`.exe`)은 ~1.3GB 내보내기
> 템플릿이 필요하다. 템플릿이 없어도 `--export-pack`으로 PCK만 구우면 엔진 바이너리 +
> PCK 조합으로 배포·실행할 수 있다(`export_presets.cfg`에 Linux/Windows 프리셋 정의).

### 단독 실행(설치 불필요) 패키지

`tools/build_standalone.sh`가 **Godot 설치 없이 실행되는** 패키지를 만든다.

```bash
tools/build_standalone.sh linux     # dist/ProjectASCENT-linux/ (+zip)
tools/build_standalone.sh windows   # dist/ProjectASCENT-windows/ (+zip)
```

- **내보내기 템플릿이 설치돼 있으면** → `--export-release`로 **엔진 내장 단일 실행
  파일**(`.x86_64`/`.exe`)을 만든다. 가장 깔끔한 배포물.
- **템플릿이 없으면** → `엔진 바이너리 + project-ascent.pck + 런처`를 한 폴더에 묶는다.
  PCK가 엔진과 같은 이름이면 자동 로드되고, 런처(`run.sh`/`run.bat`)가 확실히 실행한다.
  → 사용자는 Godot을 따로 설치하지 않는다.

**Windows `.exe` 만들기 (내 PC에서, 1회):** Godot 4.5.2 + 내보내기 템플릿을 설치한 뒤
`Project > Export`에서 Windows 프리셋으로 Export, 또는 `tools/build_standalone.sh windows`.
템플릿 없이 간단히: godotengine.org에서 Windows용 Godot를 받아 `project-ascent.exe`로
이름을 바꿔 `project-ascent.pck` 옆에 두면 더블클릭으로 실행된다.

### 모바일 출시 준비

모바일은 현재 터치 클릭 입력과 16:9 가로 화면 기준 UI까지 맞춘 **준비 단계**다.
Android/iOS 내보내기 프리셋과 플랫폼 SDK를 설치한 뒤 `tools/build_mobile.sh`로
사전점검과 내보내기를 실행한다. 자세한 절차는 [docs/MOBILE.md](docs/MOBILE.md).

---

## 도구(`tools/`)

| 스크립트 | 용도 |
|---|---|
| `gen_cards.gd` | 카드 `.tres` 대량 생성(기본판 + 강화판) |
| `gen_enemies.gd` | 적 `.tres` 생성(층·의도·페이즈 포함) |
| `gen_relics.gd` | 유물 `.tres` 생성(트리거형/수치보정형) |
| `gen_characters.gd` | 캐릭터 `.tres` 생성(시작 덱/유물/큐레이션 풀) |
| `gen_placeholder_art.gd` | 절차적 플레이스홀더 아트 PNG 생성(아트 파이프라인 예시) |
| `balance_sim.gd` | 캐릭터별 다중 시드 런을 자동 정책+보상 성장으로 시뮬해 완주율 측정 |
| `capture_screens.sh` | 현재 OS에 맞는 실제 렌더러로 스크린샷 캡처 실행 |
| `capture_screens.gd` | 주요 화면을 실렌더해 스크린샷 저장 |
| `build_demo.sh` | PCK 빌드 + 부팅 스모크 + 배포 zip |
| `build_standalone.sh` | 단독 실행 패키지(템플릿 있으면 단일 실행 파일, 없으면 엔진+PCK+런처) |
| `build_mobile.sh` | Android/iOS 프리셋·SDK 사전점검 후 모바일 내보내기 |

```bash
godot --headless --path . --script res://tools/balance_sim.gd   # 밸런스 측정
```

---

## 개발 진행

### 로드맵 1~18단계 (데모 완성)

<details>
<summary>프로토타입(1~9) · 알파(10~15) · 베타(16~17) · 릴리스(18) — 펼쳐 보기</summary>

- [x] 1: 프로젝트 구조 + autoload + SceneLoader 화면 전환
- [x] 2: RunState / RNGService / Database 로더
- [x] 3: 카드 Resource 구조 (샘플 5종 + 강화판)
- [x] 4: 캐릭터·적·유물·상태이상 데이터 구조
- [x] 5: 전투 엔진 프로토타입 (상태 머신 + 상태이상 틱 + 시뮬)
- [x] 6: 카드 사용·효과 처리 (DamageCalculator + 효과 18종 + TriggerHub)
- [x] 7: 적 AI·의도 (IntentSelector 5종 + 보스 + 의도 사전 계산)
- [x] 8: 기본 전투 UI (BattleScene/CardView/EnemyView/PlayerPanel)
- [x] 9: 덱/더미 열람 UI + 속성 표현 — **프로토타입 완료**
- [x] 10: 보상 시스템 (RewardGenerator + RewardScreen)
- [x] 11: 맵 시스템 (MapGenerator 시드 결정적 + RunMap)
- [x] 12: 이벤트/상점/휴식 화면 + 샘플 이벤트
- [x] 13: 유물 발동 시스템 (RelicManager)
- [x] 14: 저장/불러오기 (JSON, 자동 저장, 이어하기, 라운드트립)
- [x] 15: 디버그 패널(F1) — **알파 완료: 런이 돌아간다**
- [x] 16: 콘텐츠 확장 + 1층 완주 밸런스
- [x] 17: 절차적 SFX + 피격 연출 + 설정 화면
- [x] 18: 데모 빌드·배포 준비 — **데모 완성**

</details>

### 포스트-데모 확장 (`main` 병합 완료)

- [x] **CI**: GitHub Actions로 PR마다 테스트 + 빌드 스모크 자동 실행
- [x] **4개 층(Act)** 진행 구조 + 4층 최종 보스 "원초의 불꽃"
- [x] **대량 콘텐츠**: 카드 87 / 유물 25 / 캐릭터 5 / 적 26
- [x] **승천(Ascension) 난이도** 0~20 (`data/balance/ascension_config.tres`)
- [x] **메타 진행 + 기록 화면** (영구 프로필)
- [x] **일일/커스텀 시드 도전**
- [x] **아트 배선** (`art_path` → 스프라이트, 폴백 텍스트)
- [x] **모드 시스템**: `user://mods/`·`res://mods/`의 `.tres`를 자동 로드/오버라이드. 코드 없이 콘텐츠 추가 ([docs/MODDING.md](docs/MODDING.md))
- [x] **다중 적 인카운터**: 일반 전투가 확률적으로 2기 무리로 구성 (엘리트·보스는 단일)
- [x] **물약/소모품**: 전투 중 즉시 발동 소모품 6종, 슬롯 3칸, 보상 드랍
- [x] **업적 + 해금**: 업적 5종, 캐릭터 2명 해금 게이팅(첫 승리·승천5)

다음 후보는 [docs/ROADMAP.md](docs/ROADMAP.md) 참조.

---

## 설계 하드 제약 (준수 중)

1. UI에 게임 로직 없음 — 로직은 순수 `RefCounted` 계층
2. 카드별 `if` 분기 금지 — 효과 합성 데이터로 동작
3. 모든 난수는 `RNGService` 경유 (직접 `randi()` 금지)
4. 로직의 매직 넘버 금지 — 밸런스는 `data/balance/`
5. 각 작업은 구현 → 테스트 → 커밋
6. 콘텐츠는 전부 오리지널 (상업 게임 복제 금지)
