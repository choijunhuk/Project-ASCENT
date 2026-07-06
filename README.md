# Project ASCENT

Godot 4 기반 오리지널 턴제 덱빌딩 로그라이크. (작업용 코드네임 — 게임명은 추후 변경 가능)

설계 전문은 [DESIGN.md](DESIGN.md) 참조. 모든 개발은 그 문서의 18단계 로드맵을 따른다.

## 요구 사항

- Godot **4.3+** (개발 기준: 4.5.2-stable)

## 실행

```bash
godot --path .            # 에디터 없이 실행
```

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
- [ ] 8단계: 기본 전투 UI (BattleScene/CardView/EnemyView) (다음)
