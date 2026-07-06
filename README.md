# Project ASCENT

Godot 4 기반 오리지널 턴제 덱빌딩 로그라이크. (작업용 코드네임 — 게임명은 추후 변경 가능)

설계 전문은 [DESIGN.md](DESIGN.md) 참조. 모든 개발은 그 문서의 18단계 로드맵을 따른다.

## 스크린샷

| 메인 메뉴 | 노드 맵 |
|---|---|
| ![메인 메뉴](docs/screenshots/main_menu.png) | ![노드 맵](docs/screenshots/run_map.png) |
| **캐릭터 선택** | **전투** |
| ![캐릭터 선택](docs/screenshots/character_select.png) | ![전투](docs/screenshots/battle.png) |

> 스크린샷은 `tools/capture_screens.gd` 로 실제 렌더해 자동 생성한다:
> `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --script res://tools/capture_screens.gd`

## 요구 사항

- Godot **4.3+** (개발 기준: 4.5.2-stable)

## 실행

```bash
godot --path .            # 에디터 없이 실행
```

### 플레이 테스트 (전투 데모, 8단계~)

1. 실행 후 메인 메뉴에서 **새 게임** → **캐릭터 선택**에서 캐릭터를 고르고 **전투 시작 (데모)**.
2. 전투: 손패의 카드를 **클릭**해 사용. 대상 지정 카드(공격 등)는 카드 클릭 후 **적을 클릭**해 대상 지정(같은 카드 재클릭 시 취소). 방어/드로우 등 비대상 카드는 클릭 즉시 발동.
3. 에너지(기본 3)를 다 쓰면 **턴 종료**로 적 턴 진행. 적 처치 시 승리, 체력 0이면 패배 → 결과 화면에서 메뉴 복귀.
4. 우측 하단 **뽑기/버림/소멸** 버튼을 눌러 각 더미를 열람(오버레이). 카드에는 소멸/휘발/보존 속성 뱃지가 표시된다.
5. 헤드리스 환경에서 렌더 확인: `xvfb-run -a godot --path .`

> **알파(1~15단계) 완료 상태 — "런이 돌아간다"**: 캐릭터 선택 → 노드 맵 →
> 전투/이벤트/상점/휴식 → 보상으로 덱·유물·골드가 누적되고, 노드 완료마다 자동 저장되어
> 메뉴의 "이어하기"로 복귀할 수 있다. 시드 고정 시 맵·전투가 재현된다.

### 알파 런 플레이 흐름 (10~15단계)

1. 새 게임 → 캐릭터 선택 → **모험 시작** → 노드 맵 진입.
2. 맵 하단의 밝은 **시작 노드**를 클릭해 진행. 전투 노드는 전투로, `?`는 이벤트, 상점/휴식은 각 화면으로.
3. 전투 승리 → 보상(골드/카드 3택1/엘리트·보스는 유물) → 맵 복귀. 골드·덱·유물이 누적된다.
4. 유물은 전투에서 자동 발동(예: 낡은 숫돌 → 전투 시작 시 완력 +1).
5. 노드를 마칠 때마다 자동 저장. 종료 후 메뉴 **이어하기**로 복귀.
6. 개발 빌드에서 **F1** → 디버그 패널(골드/회복/카드·유물 추가, 전투 즉시 승리, 시드 표시).

## 테스트

자체 경량 러너(`tests/test_runner.gd`) 사용:

```bash
godot --headless --path . --import                                # 최초 1회
godot --headless --path . --script res://tests/test_runner.gd    # 전체 테스트
```

## 데모 빌드·배포 (18단계)

배포 산출물은 커밋하지 않는다(`build/`, `dist/`는 `.gitignore`). 아래 스크립트가
PCK를 굽고 부팅 스모크 테스트까지 수행한 뒤 itch.io 업로드용 zip을 만든다.

```bash
tools/build_demo.sh          # build/project-ascent.pck + dist/project-ascent-<버전>.zip
```

빌드된 데모는 엔진 실행 파일만 있으면 클린 머신에서 바로 돈다:

```bash
godot --main-pack build/project-ascent.pck            # 데모 실행
xvfb-run -a godot --main-pack build/project-ascent.pck  # 헤드리스 렌더 확인
```

> **내보내기 템플릿 없이 빌드**: 정식 실행 파일(`.x86_64`/`.exe`)은 1.3GB 내보내기
> 템플릿이 필요하다. 템플릿이 없어도 `--export-pack`으로 PCK만 구우면 위처럼 엔진
> 바이너리 + PCK 조합으로 배포·실행할 수 있다(`export_presets.cfg`에 Linux/Windows
> 프리셋 정의). 템플릿 설치 후에는 `godot --headless --export-release "Linux/X11"`로
> 단일 실행 파일까지 만들 수 있다.

## 구조 요약

| 경로 | 내용 |
|---|---|
| `autoload/` | 전역 싱글톤 7종 (EventBus, Database, GameManager, RunManager, SceneLoader, AudioManager, SaveManager) |
| `scenes/` | 화면·뷰 (표시 전용 — 게임 로직 금지) |
| `scripts/` | 순수 로직 (RefCounted, 씬 트리 없이 테스트 가능) |
| `resources/` | 커스텀 Resource 클래스 정의 |
| `data/` | 콘텐츠 .tres (카드/적/유물/이벤트/상태이상/밸런스) |
| `tests/` | 단위 테스트 |

## 진행 상황

- [x] 1단계: 프로젝트 구조 + autoload + SceneLoader 화면 전환
- [x] 2단계: RunState / RNGService / Database 로더
- [x] 3단계: 카드 Resource 구조 (샘플 카드 5종 + 강화판)
- [x] 4단계: 캐릭터·적·유물·상태이상 데이터 구조 (수습 검투사, 적 3, 유물 3, 상태이상 5)
- [x] 5단계: 전투 엔진 프로토타입 (상태 머신 + 더미 + 상태이상 틱 + 시뮬레이션)
- [x] 6단계: 카드 사용·효과 처리 (DamageCalculator 파이프라인 + 효과 18종 + TriggerHub)
- [x] 7단계: 적 AI·의도 (IntentSelector 5종 + 보스 2종 + 의도 사전 계산)
- [x] 8단계: 기본 전투 UI (BattleScene/CardView/EnemyView/PlayerPanel — 클릭 전투)
- [x] 9단계: 덱/더미 열람 UI + retain/ethereal/exhaust 표현 — **프로토타입(1~9단계) 완료**
- [x] 10단계: 보상 시스템 (RewardGenerator + RewardScreen, 승리→보상→덱 반영)
- [x] 11단계: 맵 시스템 (MapGenerator 시드 결정적 + RunMap 이동, 보스 도달 보장)
- [x] 12단계: 이벤트/상점/휴식 화면 + 샘플 이벤트 5종 (맵 노드 라우팅)
- [x] 13단계: 유물 발동 시스템 (RelicManager + 유물 8종, 타이밍/카운터/수치보정)
- [x] 14단계: 저장/불러오기 (JSON, 자동 저장, 이어하기, 라운드트립 동등성)
- [x] 15단계: 디버그 패널(F1) — **알파(10~15단계) 완료: 런이 돌아간다**
- [x] 16단계: 콘텐츠 확장 (카드 63/적 14/유물 17/이벤트 10/상태 7, 1층 완주)
- [x] 17단계: 절차적 SFX + 피격 연출 + 설정 화면(볼륨/입력방식)
- [x] 18단계: 데모 빌드·배포 준비 (`--export-pack` PCK + 부팅 스모크 테스트 + itch.io zip, 클린 실행 확인) — **데모 완성**

### 포스트-데모 확장

- [x] CI: GitHub Actions (`ci.yml`) — PR마다 테스트 + 빌드 스모크 자동 실행
- [x] 콘텐츠 확장: **4개 층(Act)** 진행 구조 (보스 처치 시 다음 층 진입, 마지막 층 보스=런 승리), 적 26종(층별 일반/엘리트/보스, 4층 최종 보스 "원초의 불꽃")
- [x] 대량 콘텐츠: 카드 **87종**, 유물 **25종**, 플레이어블 **캐릭터 5명**(수습 검투사·철벽 수문장·독칼 밀정·불꽃 검객·피의 광전사)
- [x] **승천(Ascension) 난이도**: 캐릭터 선택에서 승천 레벨(**0~20**)을 올리면 적 체력·시작 완력이 늘고 시작 체력이 줄어든다. 수치는 `data/balance/ascension_config.tres`, 적 강화는 상태 시스템 재사용(데미지 파이프라인 무변경)
- [x] **메타 진행 + 기록**: 런 종료 시 결과(승/패·승천·도달 층·턴)를 영구 프로필(`user://save/profile.json`)에 기록. 메인 메뉴 "기록"에서 총 런/승률·캐릭터별 최고 승천·최근 런 열람
- [x] **일일/커스텀 시드 도전**: 캐릭터 선택에서 시드 입력 또는 "오늘의 도전"(날짜 파생 시드) → 같은 시드는 같은 맵/전투를 재현
- [x] **아트 배선**: `art_path`를 지정하면 카드/적이 스프라이트로 표시, 없으면 텍스트 폴백([assets/art/README.md](assets/art/README.md))
