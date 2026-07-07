extends Node
## AudioManager — sound_key 기반 SFX 재생 + 볼륨 관리.
## 외부 오디오 에셋 없이 절차적으로 간단한 톤을 구워 재생한다(무음 방지).
## 에셋이 준비되면 _sfx_streams 를 로드된 스트림으로 교체하면 된다(훅 유지).

const MIX_RATE: int = 22050
const POOL_SIZE: int = 8

var master_volume: float = 0.8
var sfx_volume: float = 0.9

var _sfx_streams: Dictionary = {}   # StringName -> AudioStreamWAV
var _bgm_streams: Dictionary = {}   # StringName -> AudioStreamWAV
var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _current_bgm: StringName = &""
var _next_player: int = 0
var _ready_done: bool = false


func _ready() -> void:
	ensure_ready()
	# 저장된 설정을 모든 autoload 준비 후 반영
	call_deferred("_load_saved_settings")


## --script 등 _ready 미보장 상황에서도 최초 사용 시 초기화되도록 멱등 보장.
func ensure_ready() -> void:
	if _ready_done:
		return
	_ready_done = true
	_build_sfx()
	_build_bgm()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.finished.connect(_restart_bgm)
	add_child(_bgm_player)
	_apply_volume()


func _load_saved_settings() -> void:
	var s: Dictionary = SaveManager.load_settings()
	master_volume = float(s.get("master_volume", master_volume))
	sfx_volume = float(s.get("sfx_volume", sfx_volume))
	_apply_volume()


# ── 공개 API ─────────────────────────────────────────────────

func play_sfx(sound_key: StringName) -> void:
	ensure_ready()
	if sound_key == &"" or not _sfx_streams.has(sound_key):
		return
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	player.stream = _sfx_streams[sound_key]
	if not player.is_inside_tree():
		return
	player.play()


func play_bgm(track_key: StringName = &"bgm_default") -> void:
	ensure_ready()
	var key: StringName = track_key if _bgm_streams.has(track_key) else &"bgm_default"
	if _current_bgm == key and _bgm_player.playing:
		return
	_current_bgm = key
	_bgm_player.stream = _bgm_streams[key]
	if not _bgm_player.is_inside_tree():
		return
	_bgm_player.play()


func stop_bgm() -> void:
	ensure_ready()
	_current_bgm = &""
	_bgm_player.stop()


func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	_apply_volume()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volume()


func _apply_volume() -> void:
	# 마스터 버스 볼륨 + 개별 플레이어 볼륨(SFX)
	var master_db: float = linear_to_db(maxf(0.0001, master_volume))
	AudioServer.set_bus_volume_db(0, master_db)
	AudioServer.set_bus_mute(0, master_volume <= 0.001)
	var sfx_db: float = linear_to_db(maxf(0.0001, sfx_volume))
	for p: AudioStreamPlayer in _players:
		p.volume_db = sfx_db
	if _bgm_player != null:
		_bgm_player.volume_db = linear_to_db(maxf(0.0001, 0.35))


# ── 절차적 SFX 생성 ──────────────────────────────────────────

func _build_sfx() -> void:
	# key: [주파수, 지속(s), 파형(0 사인 1 사각 2 삼각), 볼륨]
	_sfx_streams[&"sfx_card"] = _bake([[520.0, 0.05, 1, 0.4]])
	_sfx_streams[&"sfx_draw"] = _bake([[660.0, 0.05, 0, 0.35]])
	_sfx_streams[&"sfx_attack_light"] = _bake([[300.0, 0.07, 1, 0.5], [200.0, 0.05, 1, 0.4]])
	_sfx_streams[&"sfx_attack_heavy"] = _bake([[150.0, 0.12, 1, 0.6], [110.0, 0.10, 2, 0.5]])
	_sfx_streams[&"sfx_hit"] = _bake([[180.0, 0.09, 1, 0.55]])
	_sfx_streams[&"sfx_block"] = _bake([[340.0, 0.10, 0, 0.45]])
	_sfx_streams[&"sfx_win"] = _bake([[440.0, 0.09, 2, 0.4], [554.0, 0.09, 2, 0.4], [660.0, 0.14, 2, 0.45]])
	_sfx_streams[&"sfx_lose"] = _bake([[300.0, 0.14, 2, 0.4], [200.0, 0.18, 2, 0.4]])
	_sfx_streams[&"sfx_button"] = _bake([[760.0, 0.03, 1, 0.3]])
	_sfx_streams[&"sfx_buy"] = _bake([[600.0, 0.05, 2, 0.4], [800.0, 0.06, 2, 0.4]])


func _build_bgm() -> void:
	_bgm_streams[&"bgm_default"] = _bake([
		[196.0, 0.28, 2, 0.18],
		[246.94, 0.28, 2, 0.16],
		[293.66, 0.28, 2, 0.15],
		[246.94, 0.28, 2, 0.14],
		[174.61, 0.28, 2, 0.17],
		[220.0, 0.28, 2, 0.15],
		[261.63, 0.28, 2, 0.14],
		[220.0, 0.28, 2, 0.13],
	])


func _restart_bgm() -> void:
	if _current_bgm == &"" or _bgm_player == null:
		return
	if not _bgm_player.is_inside_tree():
		return
	_bgm_player.play()


## 톤 시퀀스를 이어붙여 AudioStreamWAV 로 굽는다. 각 톤은 지수 감쇠 엔벨로프.
func _bake(tones: Array) -> AudioStreamWAV:
	var samples: PackedByteArray = PackedByteArray()
	for tone: Array in tones:
		var freq: float = tone[0]
		var dur: float = tone[1]
		var wave: int = tone[2]
		var vol: float = tone[3]
		var n: int = int(MIX_RATE * dur)
		for i in n:
			var t: float = float(i) / MIX_RATE
			var phase: float = fmod(freq * t, 1.0)
			var s: float = 0.0
			match wave:
				1:  # 사각
					s = 1.0 if phase < 0.5 else -1.0
				2:  # 삼각
					s = 4.0 * absf(phase - 0.5) - 1.0
				_:  # 사인
					s = sin(TAU * phase)
			var env: float = exp(-5.0 * t / maxf(0.001, dur))
			var val: int = int(clampf(s * vol * env, -1.0, 1.0) * 32767.0)
			samples.append(val & 0xFF)
			samples.append((val >> 8) & 0xFF)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = samples
	return stream
