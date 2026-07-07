extends Node
## SaveManager — 런 저장/불러오기 (JSON). 콘텐츠는 전부 id 로 저장하고 로드 시 Database 에서 재해석한다.
## 저장 시점: 노드 완료(맵 복귀) 시 자동 저장. 전투 중 저장은 v1 미지원 —
## 전투 중 종료 시 해당 전투 시작(직전 맵) 시점으로 복원된다.
## 스키마 버전(save_version) + 마이그레이션 훅으로 향후 밸런스 패치와 호환.

const SAVE_DIR: String = "user://save"
const RUN_SAVE_PATH: String = "user://save/run_save.json"
const PROFILE_PATH: String = "user://save/profile.json"
const SETTINGS_PATH: String = "user://save/settings.json"
const SAVE_VERSION: int = 1


func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func has_run_save() -> bool:
	return FileAccess.file_exists(RUN_SAVE_PATH)


# ── 직렬화 (순수, 테스트 용이) ───────────────────────────────

## RunState → 저장 사전 (버전 포함)
func serialize_run(run: RunState) -> Dictionary:
	return {"save_version": SAVE_VERSION, "run": run.to_save_dict()}


## 저장 사전 → RunState (Database 로 콘텐츠 재해석). content 는 get_entry 를 가진 무엇이든.
func deserialize_run(data: Dictionary, content: Object) -> RunState:
	data = _migrate(data)
	var d: Dictionary = data.get("run", {})
	var run_seed: int = int(str(d.get("run_seed", "0")))
	var run := RunState.new(StringName(d.get("character_id", "")), int(d.get("max_hp", 1)),
		int(d.get("gold", 0)), run_seed)
	run.current_hp = int(d.get("current_hp", run.max_hp))
	run.act = int(d.get("act", 1))
	run.ascension = int(d.get("ascension", 0))
	run.current_node_id = int(d.get("current_node_id", -1))
	run.potions.clear()
	for pid: Variant in d.get("potions", []):
		run.potions.append(StringName(pid))

	run.visited_node_ids.clear()
	for v: Variant in d.get("visited_node_ids", []):
		run.visited_node_ids.append(int(v))

	run.deck.clear()
	for cd: Variant in d.get("deck", []):
		var card_data: CardData = content.get_entry(&"cards", StringName(cd.get("id", ""))) as CardData
		if card_data != null:
			run.deck.append(CardInstance.new(card_data, bool(cd.get("upgraded", false))))

	run.relics.clear()
	for rd: Variant in d.get("relics", []):
		var relic_data: RelicData = content.get_entry(&"relics", StringName(rd.get("id", ""))) as RelicData
		if relic_data != null:
			var inst := RelicInstance.new(relic_data)
			var counters: Dictionary = rd.get("counters", {})
			for ck: Variant in counters:
				inst.counters[int(ck)] = int(counters[ck])
			run.relics.append(inst)

	run.event_log.clear()
	for ev: Variant in d.get("event_log", []):
		run.event_log.append(ev)
	run.flags = (d.get("flags", {}) as Dictionary).duplicate(true)
	run.rng.set_save_state(d.get("rng", {}))
	return run


# ── 파일 IO ──────────────────────────────────────────────────

func save_run() -> bool:
	if not RunManager.has_active_run():
		return false
	_ensure_dir()
	var payload: Dictionary = serialize_run(RunManager.run_state)
	var file: FileAccess = FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: 저장 파일 열기 실패")
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	EventBus.save_completed.emit()
	return true


## 자동 저장 (노드 완료 시). 실패해도 게임 흐름을 막지 않는다.
func autosave() -> void:
	if RunManager.has_active_run():
		save_run()


func load_run() -> bool:
	if not has_run_save():
		return false
	var file: FileAccess = FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null or not parsed is Dictionary:
		push_error("SaveManager: 저장 파일 파싱 실패")
		return false
	var run: RunState = deserialize_run(parsed, Database)
	RunManager.adopt_loaded_run(run)
	EventBus.load_completed.emit()
	return true


func delete_run_save() -> void:
	if has_run_save():
		DirAccess.remove_absolute(RUN_SAVE_PATH)


# ── 설정 ─────────────────────────────────────────────────────

const DEFAULT_SETTINGS: Dictionary = {
	"master_volume": 0.8,
	"sfx_volume": 0.9,
	"input_mode": "click",  # click | drag (드래그는 후속 과제)
	"screen_shake": true,   # 전투 피격/공격 흔들림 연출
}


func load_settings() -> Dictionary:
	var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
	if not FileAccess.file_exists(SETTINGS_PATH):
		return settings
	var file: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return settings
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		settings.merge(parsed, true)
	return settings


func save_settings(settings: Dictionary) -> void:
	_ensure_dir()
	var file: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(settings, "\t"))
	file.close()


# ── 플레이어 프로필 (메타 진행/통계) ────────────────────────
func load_profile() -> PlayerProfile:
	if not FileAccess.file_exists(PROFILE_PATH):
		return PlayerProfile.new()
	var file: FileAccess = FileAccess.open(PROFILE_PATH, FileAccess.READ)
	if file == null:
		return PlayerProfile.new()
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return PlayerProfile.from_dict(parsed)
	return PlayerProfile.new()


func save_profile(profile: PlayerProfile) -> void:
	_ensure_dir()
	var file: FileAccess = FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(profile.to_dict(), "\t"))
	file.close()


## 한 런 종료를 프로필에 기록(로드→추가→업적 평가→저장). 갱신된 프로필을 반환.
## 새로 획득한 업적은 EventBus.achievements_earned 로 알린다.
func record_run_result(entry: Dictionary) -> PlayerProfile:
	var profile: PlayerProfile = load_profile()
	profile.record(entry)
	var earned: Array[StringName] = Achievements.newly_earned(profile)
	for id: StringName in earned:
		profile.achievements.append(id)
	save_profile(profile)
	if not earned.is_empty():
		EventBus.achievements_earned.emit(earned)
	return profile


# ── 마이그레이션 훅 ──────────────────────────────────────────

func _migrate(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("save_version", 0))
	# 향후 스키마 변경 시 버전별 변환을 여기에 추가한다.
	if version > SAVE_VERSION:
		push_warning("SaveManager: 미래 버전 세이브(%d) — 최선 시도" % version)
	return data
