# Project ASCENT

Godot 4 기반 오리지널 턴제 덱빌딩 로그라이크. (작업용 코드네임 — 게임명은 추후 변경 가능)

설계 전문은 [DESIGN.md](DESIGN.md) 참조. 모든 개발은 그 문서의 18단계 로드맵을 따른다.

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

> **프로토타입(1~9단계) 완료 상태**: 캐릭터 선택 → 단일 전투를 마우스로 완주할 수 있다.
> 맵·보상·상점 등 런 전체 흐름은 알파(10~15단계)에서 연결된다.

## 테스트

자체 경량 러너(`tests/test_runner.gd`) 사용:

```bash
godot --headless --path . --import                                # 최초 1회
godot --headless --path . --script res://tests/test_runner.gd    # 전체 테스트
```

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
- [ ] 15단계: 디버그 패널·테스트 도구 (알파 마무리) (다음)
