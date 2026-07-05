extends Node
## AudioManager — BGM/SFX 재생 스텁 (17단계에서 실제 구현).
## sound_key 훅은 지금부터 모든 시스템이 이 API로만 호출한다.

## sound_key → 스트림 경로 매핑 (17단계에서 채움)
var _sfx_map: Dictionary = {}
var _bgm_map: Dictionary = {}


func play_sfx(sound_key: StringName) -> void:
	if not _sfx_map.has(sound_key):
		return  # 스텁: 미등록 키는 조용히 무시
	# TODO(17단계): AudioStreamPlayer 풀에서 재생


func play_bgm(track_key: StringName) -> void:
	if not _bgm_map.has(track_key):
		return
	# TODO(17단계): 크로스페이드 재생


func stop_bgm() -> void:
	pass  # TODO(17단계)
