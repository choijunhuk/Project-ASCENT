extends IntentSelector
## ScriptedBossPattern 예시 — "충전 후 강타" 기믹.
## charge_turns 회 방어 자세로 충전한 뒤 강타 1회, 다시 충전으로 순환한다.
## 커스텀 셀렉터는 자체 상태(카운터)를 전투 내내 유지할 수 있다.
##
## 요구 move id: mv_charge(충전/방어), mv_blast(강타). 없으면 가중치 랜덤 폴백.

var charge_turns: int = 2
var _charged: int = 0


func select_move(enemy: EnemyInstance, battle: RefCounted) -> EnemyMoveData:
	var charge: EnemyMoveData = enemy.data.get_move(&"mv_charge")
	var blast: EnemyMoveData = enemy.data.get_move(&"mv_blast")
	if charge == null or blast == null:
		return IntentSelector.weighted_pick_move(enemy.data.moves, battle)
	if _charged >= charge_turns:
		_charged = 0
		return blast
	_charged += 1
	return charge
