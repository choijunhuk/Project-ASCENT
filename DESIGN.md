# Project ASCENT — Godot 4 기반 오리지널 덱빌딩 로그라이크 설계 문서 v1.0

> 이 문서는 개발 마스터 지시문이다. 모든 세션에서 에이전트는 이 문서를 기준으로 작업한다.
> 실제 구현이 문서와 달라지는 결정을 내리면 이 문서를 갱신한다. (갱신 이력은 문서 말미 "설계 변경 기록" 참조)

## 1. 프로젝트 개요

- **장르**: 싱글 플레이 턴제 덱빌딩 로그라이크
- **엔진**: Godot 4.x (4.3 이상 권장)
- **언어**: GDScript 기본. 성능 병목이나 복잡한 타입 시스템이 필요한 코어 모듈에 한해 C# 전환을 제안할 수 있으나, 초기에는 GDScript로 통일한다.
- **플랫폼**: PC(Windows/Linux) 우선. 해상도 1920×1080 기준, UI는 앵커 기반으로 다른 해상도에 대응.
- **개발 철학**: 빠른 MVP보다 **오래 확장 가능한 구조**를 우선한다. 콘텐츠보다 시스템을 먼저 안정화한다.

## 2. 게임 핵심 목표

플레이어는 캐릭터 하나를 선택해 한 번의 "런(run)"을 진행한다. 노드 기반 맵을 따라 이동하며 전투·이벤트·상점·휴식을 거치고, 전투 보상으로 덱과 유물을 강화하며, 층 보스를 처치해 런을 클리어한다. 체력이 0이 되면 런이 끝난다. 핵심 재미는 다음 세 가지다.

1. **덱 구축의 의사결정**: 카드를 추가할지 스킵할지, 제거할지, 강화할지의 선택이 런 전체에 누적된다.
2. **전투의 퍼즐성**: 적의 다음 행동 의도가 공개되므로, 매 턴 손패·에너지·상태이상을 조합해 최적 수를 찾는다.
3. **런 단위의 리스크 관리**: 엘리트 도전, 이벤트 도박, 휴식 vs 강화 같은 경로 선택.

## 3. 참고할 장르 구조

Slay the Spire, Monster Train, Wildfrost 등이 확립한 덱빌딩 로그라이크의 **장르 문법**(턴제 카드 전투, 에너지 시스템, 의도 표시, 노드 맵, 3장 중 1장 보상 등)을 참고한다. 단, **특정 상용 게임의 고유 카드명·유물명·캐릭터명·몬스터명·이미지·사운드·UI 문구·고유 설정·고유 밸런스 수치를 그대로 복제하지 않는다.** 모든 이름, 수치, 세계관은 이 프로젝트 고유의 것으로 새로 만든다. 임시 이름이 필요하면 `atk_strike_basic` 같은 중립적 ID와 원본과 다른 표시명을 사용한다.

## 4. Godot 기술 스택

- Godot 4.x, GDScript (정적 타이핑 스타일: 모든 변수·함수에 타입 명시)
- 데이터: **커스텀 `Resource` 클래스(.tres)** 를 1차 데이터 포맷으로 사용한다. 카드/적/유물/이벤트/상태이상/캐릭터 정의는 전부 Resource로 만들고, 밸런스 일괄 수정이나 외부 툴 연동이 필요해지면 JSON 임포트 파이프라인을 추가할 수 있다.
- 시그널 기반 이벤트 버스(EventBus autoload)로 시스템 간 결합도를 낮춘다.
- 버전 관리: git. `.gitignore`에 `.godot/` 포함. 의미 있는 단위로 커밋한다.
- 테스트: 자체 경량 테스트 러너(`tests/`)로 코어 로직(전투 엔진, 효과 처리, 덱 조작)에 단위 테스트를 작성한다.
  - (변경 기록 #1: 원안은 "GUT 또는 자체 러너 택일"이었으나, 개발 환경에서 GUT 애드온 획득이 불가하여 자체 러너로 확정)

## 5. 전체 씬 구조

아래를 기본안으로 하되, 더 나은 구조가 있으면 이유를 설명하고 조정해도 된다.

```
Main.tscn              # 루트. SceneLoader가 하위에 화면을 교체 장착
MainMenu.tscn          # 새 게임 / 이어하기 / 설정 / 종료
CharacterSelect.tscn   # 캐릭터 선택 + 시작 구성 미리보기
RunMap.tscn            # 노드 기반 맵 화면
BattleScene.tscn       # 전투 화면 (일반/엘리트/보스 공용, 인자로 구분)
  ├─ PlayerPanel.tscn  # 체력/방어도/에너지/상태이상 표시
  ├─ EnemyView.tscn    # 적 1기 표시 (의도/체력/상태이상 포함, 다중 인스턴스)
  ├─ HandContainer     # CardView.tscn 다중 인스턴스
  └─ BattleLog         # 간단한 메시지 영역
CardView.tscn          # 카드 1장의 시각 표현 (전투/보상/상점/덱보기 공용)
RewardScreen.tscn      # 전투 보상 (골드/카드 3택1/유물)
ShopScreen.tscn
EventScreen.tscn       # 제목/설명/선택지 목록
RestScreen.tscn
ResultScreen.tscn      # 런 클리어/게임 오버 공용 결과 화면
SettingsScreen.tscn
DeckViewScreen.tscn    # 현재 덱/뽑기더미/버림더미 열람 (오버레이)
DebugPanel.tscn        # 개발용 오버레이 (릴리즈 빌드 제외)
```

**핵심 원칙**: 씬은 "표시"만 담당한다. 전투 규칙, 카드 효과, 맵 생성, 보상 굴림은 씬 트리에 의존하지 않는 순수 클래스(RefCounted)로 작성해 씬 없이도 테스트 가능하게 한다.

## 6. 전체 폴더 구조

```
res://
├─ autoload/          # GameManager, RunManager, SceneLoader, AudioManager,
│                     # SaveManager, Database, EventBus
├─ scenes/
│  ├─ main/  menu/  battle/  cards/  enemies/  map/
│  ├─ rewards/  shop/  events/  rest/  ui/  debug/
├─ scripts/
│  ├─ core/           # 순수 로직: RunState, RNGService, 공용 유틸
│  ├─ battle/         # BattleEngine, TurnManager, DamageCalculator
│  ├─ cards/          # CardInstance, DeckManager, PileManager
│  ├─ effects/        # Effect 기반 클래스 + 개별 효과들, EffectResolver
│  ├─ enemies/        # EnemyInstance, IntentSelector, AI 패턴 클래스
│  ├─ statuses/       # StatusInstance, StatusRegistry
│  ├─ relics/         # RelicInstance, RelicManager(트리거 훅)
│  ├─ map/            # MapGenerator, MapNode, 경로 검증
│  ├─ rewards/  shop/  events/  save/  ui/  debug/
├─ resources/         # 커스텀 Resource 클래스 정의(.gd) — CardData, EnemyData 등
├─ data/              # 실제 콘텐츠 .tres 파일
│  ├─ cards/  characters/  enemies/  relics/  events/  statuses/  balance/
├─ assets/
│  ├─ art/  vfx/  sfx/  music/  fonts/
└─ tests/             # 단위 테스트
```

Autoload 싱글톤은 다음 7개로 제한한다.

| Autoload | 역할 |
|---|---|
| GameManager | 앱 전역 상태(현재 화면, 게임 모드), 최소한으로 유지 |
| RunManager | 현재 런 상태(RunState) 보유·수명 관리 |
| SceneLoader | 화면 전환 + 페이드, 씬 간 인자 전달 |
| AudioManager | BGM/SFX 재생, sound_key → 스트림 매핑 |
| SaveManager | 직렬화/역직렬화, 파일 IO |
| Database | 모든 콘텐츠 Resource 로드·조회 (id → 데이터) |
| EventBus | 전역 시그널 허브 (card_played, damage_dealt, battle_won 등) |

**전투 엔진, 효과 처리, 맵 생성, 데미지 계산은 절대 autoload에 넣지 않는다.** 이들은 생성자 주입으로 의존성을 받는 독립 클래스로 만들어 단위 테스트가 가능해야 한다.

## 7. 핵심 게임 루프

1. 메인 메뉴 → 새 게임 → 캐릭터 선택
2. RunManager가 RunState 생성: 시작 덱, 시작 체력/최대 체력, 시작 골드, 기본 유물, RNG 시드
3. MapGenerator가 층 맵 생성 → RunMap 화면 표시
4. 플레이어가 연결된 다음 노드 중 하나 선택
5. 노드 타입에 따라 분기: 일반 전투 / 엘리트 전투 / 이벤트 / 상점 / 휴식 / 보스
6. 전투: 카드로 적 전멸 시 승리 → RewardScreen → 맵 복귀
7. 덱, 체력, 골드, 유물, 상태는 RunState에 누적되어 런 전체에 유지
8. 보스 처치 → 다음 층 생성 또는 최종 층이면 ResultScreen(클리어)
9. 체력 0 → ResultScreen(게임 오버)
10. 결과 화면 → 통계 표시 → 메인 메뉴 복귀

## 8. 전투 시스템 설계

`BattleEngine`(순수 클래스)이 전투의 단일 진실 공급원이다. UI는 EventBus 시그널을 구독해 표현만 한다.

**턴 구조**
- `BATTLE_START → PLAYER_TURN_START → PLAYER_ACTION(반복) → PLAYER_TURN_END → ENEMY_TURN(적 순서대로) → PLAYER_TURN_START …` 의 상태 머신으로 구현
- 플레이어 턴 시작: 에너지를 기본치(3)로 리셋, 카드 5장 드로우, 자신의 방어도 초기화(유물/파워로 예외 가능), 턴 시작 상태이상 처리(예: 지속 피해)
- 플레이어 턴 종료: retain 아닌 손패 전부 버림, ethereal 카드 소멸, 턴 종료 상태이상 스택 감소
- 적 턴: 각 적이 공개했던 의도를 실행 → 다음 턴 의도를 새로 선정해 공개

**카드 더미**
- 뽑기 더미(draw) / 버림 더미(discard) / 소멸 더미(exhaust) 3개
- 드로우 시 뽑기 더미가 비면 버림 더미를 셔플해 뽑기 더미로 이동
- exhaust 속성 카드는 사용 후 소멸 더미로 이동, 런 내 해당 전투에서 재사용 불가

**전투 규칙**
- 카드 사용 조건: 에너지 ≥ 비용, 대상 지정 카드는 유효 대상 존재
- 방어도(block): 피해를 먼저 흡수, 기본적으로 턴 시작 시 소멸
- 피해 계산 파이프라인: `기본 피해 → 힘 등 능력치 보정 → 공격자 디버프(약화 등) 배율 → 방어자 디버프(취약 등) 배율 → 유물 보정 → 방어도 차감 → 체력 차감`. 이 순서를 `DamageCalculator` 한 곳에 고정한다.
- 다중 적: 적은 배열로 관리하며 1~5기 지원. 전체 공격 카드는 생존한 모든 적에 개별 피해 계산 적용.
- 승리 조건: 모든 적 체력 0. 패배 조건: 플레이어 체력 0.
- 승리 시 `battle_won` 시그널 → 보상 화면 전환

## 9. 카드 시스템 설계

**CardData (Resource, 불변 정의)** — 다음 속성을 가진다.

```
id: StringName            display_name: String
description: String       # {damage}, {block}, {magic} 플레이스홀더 지원
cost: int                 # -1 = X비용(현재 에너지 전부)
card_type: enum { ATTACK, SKILL, POWER, STATUS, CURSE }
rarity: enum { STARTER, COMMON, UNCOMMON, RARE, SPECIAL }
target_type: enum { SINGLE_ENEMY, ALL_ENEMIES, SELF, NONE, RANDOM_ENEMY }
effects: Array[EffectData]        # 아래 10번 참조
upgraded_version: CardData        # null이면 강화 불가
exhaust: bool   ethereal: bool   retain: bool
damage: int   block: int   magic_number: int   draw_amount: int
status_effects: Array[StatusApplication]   # 부여할 상태이상 정의
tags: Array[StringName]           # 시너지 검색용 (예: &"combo", &"aoe")
art_path: String   sound_key: StringName
```

**CardInstance (런타임)** — CardData 참조 + 강화 여부 + 전투 중 임시 수정치(비용 변동 등)를 가진 별도 클래스. 덱에는 CardInstance가 들어간다. 정의(Resource)와 인스턴스를 반드시 분리한다.

- 설명 텍스트는 플레이스홀더를 실제 수치(보정 반영)로 치환해 렌더링한다.
- 강화는 `upgraded_version`으로 교체하는 방식이 기본. 인스턴스의 `is_upgraded` 플래그와 병행 가능.

## 10. 카드 효과 처리 구조

**if/elif 덩어리 금지.** 효과는 조합 가능한 데이터 + 실행기 구조로 만든다.

- **EffectData (Resource)**: 효과 종류(enum 또는 스크립트 참조) + 파라미터. 카드/유물/이벤트/적 행동이 모두 같은 EffectData 배열을 재사용한다.
- **Effect (RefCounted) 서브클래스들**: `execute(ctx: EffectContext) -> void` 하나를 구현. 최소 다음을 구현한다.
  - DealDamageEffect, DealDamageToAllEffect, GainBlockEffect, DrawCardsEffect, GainEnergyEffect, ApplyStatusEffect, RemoveStatusEffect, ExhaustCardEffect, AddTemporaryCardEffect, UpgradeCardEffect, HealEffect, ModifyStrengthEffect, ModifyDexterityEffect, DuplicateCardEffect, DiscardCardEffect, GainGoldEffect, LoseHpEffect, TransformCardEffect
- **EffectContext**: source(카드/유물/적), user, targets, battle(BattleContext), rng, 카드면 CardContext(사용된 인스턴스, 손패 위치 등)를 담는 값 객체
- **TargetResolver**: target_type + 플레이어 선택을 실제 대상 배열로 변환
- **EffectResolver**: 효과 큐를 순차 실행. 효과 실행이 새 효과를 낳으면 큐 뒤에 추가(재귀 대신 큐). 각 실행 전후로 TriggerTiming 훅을 발화한다.
- **TriggerTiming (enum)**: ON_BATTLE_START, ON_TURN_START, ON_TURN_END, BEFORE_CARD_PLAYED, AFTER_CARD_PLAYED, BEFORE_DAMAGE_DEALT, AFTER_DAMAGE_DEALT, BEFORE_DAMAGE_TAKEN, AFTER_DAMAGE_TAKEN, ON_ENEMY_KILLED, ON_BATTLE_WON, ON_CARD_DRAWN, ON_CARD_EXHAUSTED, ON_SHUFFLE …
- **StatusModifier / RelicModifier**: 상태이상과 유물이 피해·방어·드로우 수치를 가로채 수정하는 인터페이스. DamageCalculator가 이 체인을 순서대로 통과시킨다.

이 구조 덕분에 새 카드는 "새 .tres 파일 + 기존 효과 조합"만으로 추가되어야 하고, 새 효과 타입 추가는 Effect 서브클래스 1개 작성으로 끝나야 한다.

## 11. 캐릭터 시스템 설계

**CharacterData (Resource)**: `id, display_name, description, max_hp, starting_deck: Array[CardData], starting_gold, starting_relics: Array[RelicData], passive: EffectData(옵션), card_pool: Array[CardData], ui_theme: Theme(옵션), play_style_summary: String`

- 초기 구현은 캐릭터 1명("수습 검투사" 같은 오리지널 이름)으로 시작한다.
- 단, 코드 어디에도 캐릭터를 하드코딩하지 않는다. CharacterSelect는 Database에 등록된 CharacterData 목록을 순회해 표시하고, RunState는 선택된 CharacterData로 초기화된다. 두 번째 캐릭터 추가가 ".tres 추가 + 카드 데이터 추가"만으로 가능해야 한다.
- 카드 풀은 캐릭터 전용 풀 + 공용(무색) 풀로 나눈다.

## 12. 적 시스템 및 AI 설계

**EnemyData (Resource)**: `id, display_name, max_hp(범위 min~max로 랜덤), art_path, ai_pattern: AIPatternData, is_elite, is_boss, moves: Array[EnemyMoveData]`

**EnemyMoveData**: `id, intent_type(공격/방어/버프/디버프/특수/불명), intent_value(표시할 수치), effects: Array[EffectData], weight, conditions`

**EnemyInstance (런타임)**: 현재 체력, 방어도, 상태이상 목록, 이번 턴 의도, 행동 이력.

**AI 패턴** — `IntentSelector` 인터페이스에 대한 전략 패턴으로 구현하고, 적마다 데이터로 선택한다.
- FixedSequencePattern: 고정 순서 반복
- WeightedRandomPattern: 가중치 랜덤 + "같은 행동 N회 연속 금지" 제약 지원
- ConditionalPattern: 조건(체력 비율, 턴 수, 플레이어 방어도 등) 우선 평가 → 없으면 가중치 랜덤
- PhasePattern: 체력 구간별로 서로 다른 하위 패턴 사용 (엘리트/보스용)
- ScriptedBossPattern: 보스 전용. 특수 기믹(소환, 카운트다운, 손패 오염 등)을 커스텀 스크립트로 작성 가능

의도는 적 턴이 끝난 직후(또는 전투 시작 시) 선정되어 UI에 공개된다. 의도 수치는 실제 피해 계산과 동일한 파이프라인으로 미리 계산해 표시한다(약화 걸리면 표시 수치도 줄어야 함).

## 13. 유물 시스템 설계

**RelicData (Resource)**: `id, display_name, description, rarity(공용/희귀/보스/상점/이벤트), triggers: Array[RelicTriggerData], art_path`

**RelicTriggerData**: `timing: TriggerTiming, effects: Array[EffectData], counter_max(카운터형 유물용), once_per_battle/once_per_turn 플래그`

**RelicManager**: 런 단위로 존재. EventBus/EffectResolver의 TriggerTiming 훅에 구독해, 보유 유물 중 해당 타이밍 트리거를 가진 것을 획득 순서대로 발동한다. 지원해야 할 타이밍:
- 런 시작 시 / 전투 시작 시 / 턴 시작 시 / 턴 종료 시
- 카드 사용 전·후 / 피해를 줄 때 / 피해를 받을 때
- 적 처치 시 / 전투 승리 시 / 보상 획득 시 / 상점 입장 시 / 휴식 지점 사용 시

수치 보정형 유물(예: "공격 피해 +2")은 트리거가 아니라 RelicModifier로 DamageCalculator 체인에 등록한다.

## 14. 상태이상 시스템 설계

**StatusData (Resource)**: `id, display_name, description, icon_path, is_debuff, stack_behavior(강도 누적/지속시간 누적/단일), decay(턴 종료 감소/전투 종료 소멸/영구), modifiers, tick_effects(턴 시작/종료에 실행할 효과)`

일반적인 덱빌딩 로그라이크의 상태이상 문법을 참고하되, **게임 고유의 명칭과 효과 수치로 재구성하라.** 다음 "역할군"을 커버하는 초기 세트를 설계한다:
- 공격력 증감형 (힘 계열) / 방어 획득 증감형 (민첩 계열)
- 주는 피해 감소 디버프 (약화 계열) / 받는 피해 증가 디버프 (취약 계열) / 방어 획득 감소 디버프 (쇠약 계열)
- 턴마다 피해를 주는 지속 피해형 2종 (중독 계열: 감소 스택, 화상 계열: 고정 지속)
- 덱을 오염시키는 상태 카드 / 저주 카드
- 임의 커스텀 버프/디버프를 데이터만으로 추가할 수 있는 구조

StatusInstance는 소유자(플레이어/적)별 목록으로 관리하고, 같은 id 재부여 시 stack_behavior에 따라 병합한다.

## 15. 맵 진행 시스템 설계

- 층(Act) 기반 진행. 1개 층 = 세로 15행 내외의 노드 그리드 + 최상단 보스 노드
- MapGenerator가 시드 기반으로 생성: 열 3~5개에서 시작해 위로 갈라지고 합쳐지는 경로. 모든 시작점에서 보스까지 도달 가능함을 검증한다.
- 노드 타입: 일반 전투 / 엘리트 전투 / 이벤트 / 상점 / 휴식 / 보스. 타입 배치 규칙(예: 1~4행에 엘리트 금지, 보스 직전 행은 휴식, 상점·휴식 연속 배치 제한)을 데이터화된 설정으로 관리한다.
- 이동 규칙: 현재 노드와 간선으로 연결된 다음 행 노드만 선택 가능. 방문/미방문/선택가능 상태를 시각적으로 구분.
- RNGService: 런 시드에서 파생된 스트림(맵용, 카드보상용, 전투용, 이벤트용)을 분리해 같은 시드 → 같은 런이 재현되게 한다.
- 고정 맵 모드(디버그·데모용)와 랜덤 맵 모드를 모두 지원한다.

## 16. 이벤트 시스템 설계

**EventData (Resource)**: `id, title, description, art_path, choices: Array[EventChoiceData], weight, min_act/max_act, once_per_run`

**EventChoiceData**: `text, conditions(골드 ≥ N, 체력 ≥ N, 특정 유물 보유, 특정 카드 보유 등), outcomes: Array[EventOutcomeData], result_text`

**EventOutcomeData**: 기존 EffectData 체계를 런 스코프로 재사용. 지원 결과: 체력 감소/회복, 최대 체력 증감, 골드 획득/손실, 카드 획득/제거/변환/강화, 유물 획득, 상태이상 카드 획득, **전투로 전환**(특정 EnemyEncounter 시작), **상점으로 전환**.
- 확률 분기 결과(70% 좋음 / 30% 나쁨) 지원.
- 선택 결과는 결과 텍스트로 표시하고 RunState의 이벤트 로그에 기록한다.
- 조건 미충족 선택지는 회색 처리 + 이유 표시.

## 17. 상점 시스템 설계

- 상품 슬롯: 카드 5장(캐릭터 풀 기반, 희귀도 가중), 유물 2~3개, 카드 제거 서비스 1회, 체력 회복 물약 성격의 소모품(확장 여지로 슬롯만 설계)
- 가격은 `data/balance/`의 설정 Resource에서 관리 (희귀도별 기본가 ± 랜덤 변동)
- 구매 시 골드 차감 → 상품 슬롯 제거 → RunState 반영. 골드 부족 상품은 비활성화 + 가격 붉은색 표시
- 카드 제거 서비스는 사용할수록 가격 상승(런 누적)
- 할인 이벤트/유물에 의한 가격 변동을 위해 가격 계산에 modifier 훅을 둔다

## 18. 휴식 지점 시스템 설계

- 기본 선택지 2개: **회복**(최대 체력의 30% 회복, 수치는 밸런스 설정), **단련**(덱에서 카드 1장 강화)
- 둘 중 하나만 선택 가능. 선택 후 맵 복귀
- 유물에 의한 선택지 추가/변경 훅 제공 (예: "휴식 시 추가 효과" 유물)
- 캐릭터별 고유 휴식 선택지를 나중에 추가할 수 있도록 선택지 목록을 데이터 기반으로 구성

## 19. 보상 시스템 설계

- 전투 승리 시 보상 목록: **골드**(전투 타입별 범위 랜덤) + **카드 3장 중 1장 선택(스킵 가능)** + 엘리트는 **유물 1개** 추가, 보스는 보스 유물/희귀 카드 보상
- 카드 후보 3장: 캐릭터 카드 풀에서 희귀도 가중 추첨(중복 없음). 희귀 카드가 오래 안 나오면 확률이 점증하는 보정(pity) 훅을 설계에 포함
- RewardScreen은 보상을 하나씩 수령하는 리스트 UI. 수령 즉시 RunState 반영
- "현재 덱 상태에 따른 보상 조정"(예: 공격 카드 과다 시 스킬 가중 상승)은 추첨기에 선택적 전략으로 끼울 수 있게 인터페이스만 마련 (초기엔 미사용)

## 20. 저장/불러오기 설계

- SaveManager가 담당. 저장 포맷은 **JSON** (`user://save/run_save.json`, `user://save/profile.json`, `user://save/settings.json`)
- 런 저장 내용: 시드, 캐릭터 id, 현재 체력/최대 체력, 골드, 덱(카드 id + 강화 여부 목록), 유물 id 목록(카운터 상태 포함), 맵 구조 또는 맵 시드 + 방문 경로, 현재 노드, 층 번호, 이벤트 로그, RNG 스트림 상태
- 저장 시점: **노드 완료 시 자동 저장** (맵 화면 복귀 시점). 전투 중 저장은 v1에서 지원하지 않는다 — 전투 중 종료 시 해당 전투 시작 시점으로 복원. (전투 중 저장은 확장 단계 과제로 명시)
- profile.json: 해금 요소, 누적 통계(승수, 최고 층 등) — 구조만 잡고 초기엔 최소 필드
- 모든 콘텐츠는 id로 직렬화하고 로드 시 Database에서 재해석한다. 세이브에 수치를 직접 굽지 않는다 (밸런스 패치 호환)
- 스키마에 `save_version` 필드를 넣고 마이그레이션 훅을 마련한다

## 21. UI/UX 설계

- 손패는 화면 하단에 부채꼴/일렬로 펼친다. hover 시 카드 확대 + 위로 부상
- 카드 사용: **드래그 앤 드롭 기본** (대상 지정 카드는 적에게 드롭, 비대상 카드는 임계선 위로 드래그). 클릭-클릭 방식도 설정에서 선택 가능하게 입력 레이어를 추상화한다
- 에너지 부족/대상 없음 카드는 회색 처리 + 사용 시도 시 흔들림 피드백
- 카드에는 비용, 이름, 타입, 설명(실제 수치 치환)이 항상 명확히 보인다
- 상단 HUD: 체력바, 골드, 층/노드 위치, 덱 보기 버튼, 유물 아이콘 행(hover 툴팁)
- 전투 HUD: 플레이어 에너지 구슬, 방어도 아이콘, 상태이상 아이콘 행(스택 수 표시), 뽑기/버림/소멸 더미 카운트(클릭 시 열람)
- 각 적 위에 의도 아이콘 + 수치, 체력바, 방어도, 상태이상 아이콘
- 화면 한쪽에 최근 3~5줄 전투 로그
- 맵: 선택 가능 노드 강조(점멸/외곽선), 방문 경로 표시
- 보상/상점: 카드 hover 시 확대 미리보기로 비교가 쉽게
- 모든 UI 문구는 하드코딩하지 말고 번역 키 테이블(초기엔 한국어만)로 관리한다

## 22. 애니메이션/연출 방향

원칙: **명확성과 반응성 > 화려함.** 모든 연출은 스킵/단축 가능해야 하고, 로직과 연출은 분리한다(BattleEngine은 즉시 계산, UI가 애니메이션 큐로 재생).
- 카드 hover 확대, 선택 강조, 사용 시 대상으로 날아가는 트윈
- 타격 시 적 스프라이트 흔들림 + 피해 숫자 팝업, 방어 획득 시 실드 이펙트
- 적 처치 시 페이드+디졸브, 보상 획득 시 가벼운 반짝임
- 맵 노드 선택 시 이동 라인 연출, 화면 전환은 SceneLoader의 페이드로 통일
- Tween과 AnimationPlayer 위주로 구현, 파티클은 최소한으로 시작

## 23. 사운드/이펙트 확장 방향

- AudioManager: BGM(맵/전투/보스/상점 등 상황별), SFX(sound_key 기반 조회) 버스 분리, 볼륨 설정 연동
- 초기에는 무료 라이선스(CC0) 임시 사운드 또는 무음 스텁으로 진행하되, sound_key 훅은 처음부터 모든 이벤트(카드 사용, 타격, 방어, 승리, 구매 등)에 심어둔다
- VFX도 동일하게 vfx_key 훅만 먼저 심고 에셋은 후반에 교체

## 24. 테스트 및 디버그 계획

**단위 테스트 (tests/ 폴더, 코어 로직 대상)** — 최소 다음을 커버한다:
- 카드 사용 시 에너지 차감 / 에너지 부족 시 사용 불가
- 각 Effect의 단독 동작 / 단일·전체 대상 처리
- 피해 계산 파이프라인 (힘, 약화, 취약, 방어도 조합 케이스)
- 턴 종료 시 방어도 초기화 / retain·ethereal 처리
- 드로우 시 버림 더미 셔플, 소멸 카드 처리
- 상태이상 적용·중첩·감소·해제
- 유물 트리거 타이밍별 발동
- 적 의도 선정 규칙(고정/가중치/조건/페이즈)
- 전투 승리·게임 오버 판정
- 보상 선택 후 덱 반영, 맵 노드 이동 제한, 저장→로드 왕복 동등성(라운드트립)

**DebugPanel (F1 토글, 디버그 빌드 전용)**:
- 카드 강제 드로우 / 에너지·체력·적 체력 임의 변경
- 임의 카드 덱 추가 / 임의 유물 추가
- 특정 전투 즉시 시작 / 특정 맵 노드로 점프
- 난수 시드 표시·고정 / 상세 로그 토글(효과 실행 순서 출력)
- 골드 지급, 전투 즉시 승리

## 25. 개발 단계별 로드맵

각 단계는 "무엇을 / 왜 / 완료 기준(DoD)"을 갖는다. **한 단계를 완료하고 테스트가 통과한 뒤에만 다음 단계로 진행한다.** 각 단계 완료 시 커밋하고 간단한 진행 보고를 남긴다.

**[프로토타입: 1~9단계 — "전투가 돌아간다"]**
1. **기술 설계 및 프로젝트 구조**: Godot 프로젝트 생성, 폴더 구조, autoload 스텁, EventBus 시그널 목록 정의. — DoD: 빈 화면들이 SceneLoader로 전환됨. ✅ (2026-07-05 완료)
2. **핵심 데이터 구조**: RunState, RNGService, Database 로더. DoD: 테스트에서 RunState 생성·수정 가능. ✅ (2026-07-05 완료)
3. **카드 Resource 구조**: CardData/CardInstance/EffectData 클래스 + 샘플 카드 5종(.tres). DoD: Database에서 카드 조회, 설명 치환 렌더 함수 테스트 통과. ✅ (2026-07-06 완료)
4. **캐릭터·적·유물·상태이상 데이터 구조**: 각 Resource 클래스 + 샘플 데이터(캐릭터 1, 적 3, 유물 3, 상태이상 5). DoD: 전부 Database 로드 성공. ✅ (2026-07-06 완료)
5. **전투 엔진 프로토타입**: BattleEngine 상태 머신, 턴 진행, 승패 판정 — UI 없이 테스트로만 구동. DoD: 스크립트로 전투 1판 시뮬레이션 통과. ✅ (2026-07-06 완료 — Effect 실행 구조를 6단계에서 앞당겨 기반만 구축, 피해 보정 파이프라인은 6단계)
6. **카드 사용·효과 처리**: EffectResolver, TargetResolver, DamageCalculator, 기본 효과 10종. DoD: 효과 조합 카드가 테스트에서 정확히 동작. ✅ (2026-07-06 완료 — 효과 18종 전부 구현, TriggerHub 훅 선행 구축)
7. **적 AI·의도**: IntentSelector 4종 + 의도 사전 계산. DoD: 패턴별 의도 선정 테스트 통과. ✅ (2026-07-06 완료 — 패턴 5종 전부 구현, 보스 2종 추가)
8. **기본 전투 UI**: BattleScene, CardView, EnemyView, PlayerPanel — 플레이스홀더 아트로 실제 플레이 가능. DoD: 마우스로 전투 1판 완주. ✅ (2026-07-06 완료 — BattleController + BattleFactory, 클릭 입력 방식, Xvfb 렌더 확인)
9. **덱/더미 시스템 완성 + 전투 UI 연결**: 더미 열람, retain/ethereal/exhaust UI 반영. DoD: 프로토타입 전투 데모 완성. ✅ (2026-07-06 완료 — PileViewer 오버레이 + 카드 속성 뱃지. **프로토타입 1~9단계 완료**)

**[알파: 10~15단계 — "런이 돌아간다"]**
10. **보상 시스템**: 보상 추첨기 + RewardScreen. DoD: 승리→보상→덱 반영. ✅ (2026-07-06 완료 — RewardGenerator(골드/카드 3택1 희귀도 가중+pity/유물) + RewardScreen, 런 흐름 연결)
11. **맵 시스템**: MapGenerator + RunMap. DoD: 시드 고정 시 동일 맵, 보스까지 경로 보장. ✅ (2026-07-06 완료 — 경로 워킹 생성, 도달성 보장, 배치 규칙 데이터화, RunMap 이동·복귀 흐름)
12. **이벤트/상점/휴식**: 3개 화면 + 샘플 이벤트 5종. DoD: 노드 타입별 진입·복귀 정상. ✅ (2026-07-06 완료 — EventResolver/ShopGenerator 순수 로직 + 3화면, 맵 노드 라우팅)
13. **유물 발동 시스템**: RelicManager 훅 연결 + 유물 8종. DoD: 타이밍 테스트 통과. ✅ (2026-07-06 완료 — RelicManager가 TriggerHub 구독·획득순 발동, 수치 보정형은 DamageCalculator 체인)
14. **저장/불러오기**: JSON 직렬화, 자동 저장, 이어하기. DoD: 저장→재시작→로드 라운드트립 테스트 통과. ✅ (2026-07-06 완료 — SaveManager JSON, 맵은 시드 재생성, RNG 상태 문자열 인코딩, 노드 완료 자동 저장)
15. **디버그 패널·테스트 도구**: DebugPanel 전 기능. DoD: 시드 고정 재현 플레이 가능. ✅ (2026-07-06 완료 — F1 토글 오버레이, 디버그 빌드 전용, 런/전투 컨텍스트 도구. **알파 10~15단계 완료**)

**[베타: 16~17단계 — "게임답다"]**
16. **밸런스·콘텐츠 확장**: 카드 40종+, 적 12종+(엘리트 3, 보스 1 이상), 유물 15종+, 이벤트 10종+, 상태이상 확충. 밸런스 수치는 `data/balance/` Resource로 집중 관리. DoD: 1층 런 완주가 재미 관점에서 성립. ✅ (2026-07-06 완료 — 카드 63/적 14/유물 17/이벤트 10/상태 7, 콘텐츠 생성기 tools/, 1층 완주 시뮬레이션 통과)
17. **사운드·애니메이션·연출**: 22~23번 항목 구현, 설정 화면(볼륨/입력 방식/화면). DoD: 무음·무연출 없이 플레이 가능. ✅ (2026-07-06 완료 — 절차적 SFX(무에셋), 피격 흔들림+피해 팝업, 설정 화면(볼륨/입력방식) + settings.json)

**[확장/배포: 18단계]**
18. **데모 빌드·배포 준비**: 내보내기 프리셋(Windows/Linux), 릴리즈 빌드에서 디버그 제거, 버전 표기, README, itch.io 업로드 가능한 zip. DoD: 클린 머신에서 실행 확인.

이후 확장 후보(설계만 반영해 두는 것): 2·3층 추가, 캐릭터 2호, 승천(난이도 스택) 시스템, 전투 중 저장, 데일리 시드 런, 모드 지원용 JSON 콘텐츠 로더.

## 26. 개발 에이전트에게 부여하는 자율성

다음은 더 나은 판단으로 조정할 수 있다. 단, 조정 시 이유를 코드 주석이나 진행 보고에 남긴다.
- 씬 구조·노드 구성의 세부 조정
- GDScript 유지 vs 특정 모듈 C# 제안
- Resource / JSON / Dictionary 사이의 데이터 관리 방식 세부 선택 (기본은 Resource)
- 카드 효과 처리 아키텍처의 개선 제안 (큐 방식, 커맨드 패턴 등)
- Autoload 범위 축소 (확대는 신중히)
- 카드 입력 방식(드래그/클릭)의 기본값 선택
- 맵 생성 알고리즘 선택 (단, 시드 재현성은 필수)
- 테스트 프레임워크와 디버그 도구 구조

## 27. 반드시 지켜야 할 제한 조건

- 특정 상용 게임의 고유 카드명·유물명·캐릭터명·몬스터명·이미지·사운드·문구·고유 설정·고유 밸런스 수치를 복제하지 않는다. 장르 문법만 참고하고 전부 오리지널로 재구성한다.
- 게임 로직을 UI 스크립트에 넣지 않는다. BattleEngine·EffectResolver·MapGenerator는 씬 트리 없이 단위 테스트 가능해야 한다.
- 카드 효과를 카드별 if문으로 구현하지 않는다. 효과 조합 구조를 유지한다.
- 콘텐츠보다 구조를 먼저 안정화한다. 단계 순서를 건너뛰지 않는다.
- 임시 구현(플레이스홀더 아트, 스텁 사운드)은 허용하되, 교체 가능한 훅 형태로 작성한다.
- 모든 랜덤은 RNGService를 통해서만 사용한다 (`randi()` 직접 호출 금지).
- 데이터에 없는 매직 넘버를 로직에 심지 않는다. 밸런스 수치는 data/balance/로.
- 각 단계 완료 시 테스트를 실행하고, 실패 상태로 다음 단계를 시작하지 않는다.

## 28. 작업 지시문

1. 각 단계에서: 구현 → 테스트 작성·실행 → 커밋 → "완료한 것 / 다음 단계 / 결정이 필요한 사항" 3줄 보고.
2. 사용자가 "계속"이라고 하면 다음 단계를 진행한다.
3. 설계와 구현이 달라지는 결정은 이 문서를 갱신해 기록한다.
4. 프로토타입(9단계)·알파(15단계) 완료 시점에 플레이 테스트 안내를 제공한다.

---

## 부록 A. 테스트 실행 방법

```bash
# Godot 4.x 바이너리 필요 (개발 환경: 4.5.2-stable)
godot --headless --path . --import          # 최초 1회 (임포트/클래스 캐시)
godot --headless --path . --script res://tests/test_runner.gd
```

## 부록 B. 설계 변경 기록

| # | 날짜 | 변경 | 이유 |
|---|---|---|---|
| 1 | 2026-07-05 | 테스트 프레임워크를 자체 경량 러너로 확정 | 개발 환경에서 GUT 애드온(GitHub 배포) 획득 불가. 러너는 `tests/test_runner.gd`(SceneTree 스크립트) + `tests/test_case.gd`(assert 헬퍼) 구성 |
| 2 | 2026-07-05 | 개발 기준 엔진 버전 4.5.2-stable | 개발 환경에서 획득 가능한 최소 안정판. 4.3+ 요구 충족 |
| 3 | 2026-07-06 | 이벤트 결과(EventOutcomeData)를 EffectData 재사용 대신 명시 필드로 구현 | 전투 효과(EffectData)는 대부분 BattleEngine 컨텍스트가 필요해 런 스코프에 부적합. 명시 필드(hp/gold/카드/유물/전환)가 데이터 주도·테스트 용이. 효과 조합 철학은 유지(EventResolver.apply_outcome 한 곳에 고정) |
| 4 | 2026-07-06 | 세이브에서 맵은 구조 대신 (run_seed, act) 시드로 재생성. RNG 스트림 상태는 문자열로 인코딩 | 맵은 MapGenerator 로 결정적 재생성 가능해 저장 불필요(설계 20번 "맵 시드 + 방문 경로" 채택). RNG state는 64비트라 JSON double 정밀도 손실 위험 → 문자열 저장으로 정확 복원 |
| 5 | 2026-07-06 | SFX 를 외부 에셋 없이 AudioManager 에서 절차적으로 생성(AudioStreamWAV 톤 굽기) | 개발 환경에 CC0 오디오 에셋 확보 경로가 없음. sound_key 훅은 유지되므로 에셋 준비 시 _sfx_streams 교체만으로 대체 가능. DoD "무음 없이 플레이" 충족 |
