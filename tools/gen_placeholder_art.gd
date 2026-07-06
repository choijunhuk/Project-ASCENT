extends SceneTree
## 플레이스홀더 아트 생성기 — 절차적으로 간단한 원본 아이콘 PNG를 굽는다.
## "이미지 셋을 어떻게 넣나"의 실동작 예시: 여기서 만든 PNG를 .tres 의 art_path 에
## 지정하면 CardView/EnemyView 가 자동으로 그린다(없으면 텍스트 폴백).
## 실행: godot --headless --path . --script res://tools/gen_placeholder_art.gd

const SIZE: int = 96
const CARD_DIR: String = "res://assets/art/cards"
const ENEMY_DIR: String = "res://assets/art/enemies"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(CARD_DIR)
	DirAccess.make_dir_recursive_absolute(ENEMY_DIR)

	# 카드: 붉은 바탕에 밝은 대각 슬래시 (공격 느낌)
	_save(_slash(Color(0.55, 0.12, 0.12), Color(1.0, 0.85, 0.7)),
		"%s/strike.png" % CARD_DIR)
	# 카드: 청록 바탕의 방패형 블록 (방어 느낌)
	_save(_shield(Color(0.12, 0.28, 0.4), Color(0.6, 0.85, 1.0)),
		"%s/guard.png" % CARD_DIR)
	# 적: 어두운 둥근 실루엣 (설치류 느낌)
	_save(_blob(Color(0.0, 0.0, 0.0, 0.0), Color(0.35, 0.32, 0.3)),
		"%s/rat.png" % ENEMY_DIR)

	print("플레이스홀더 아트 생성 완료")
	quit(0)


func _new_img() -> Image:
	return Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)


func _save(img: Image, path: String) -> void:
	var err: int = img.save_png(path)
	if err == OK:
		print("저장: ", path)
	else:
		push_error("저장 실패 %s: %d" % [path, err])


## 대각 슬래시.
func _slash(bg: Color, fg: Color) -> Image:
	var img := _new_img()
	img.fill(bg)
	for y in SIZE:
		for x in SIZE:
			# 대각선 밴드: |x - (SIZE - y)| < 폭
			if absi(x - (SIZE - 1 - y)) < 7:
				img.set_pixel(x, y, fg)
	return img


## 단순 방패(위 넓고 아래 뾰족).
func _shield(bg: Color, fg: Color) -> Image:
	var img := _new_img()
	img.fill(bg)
	var cx: float = SIZE * 0.5
	for y in SIZE:
		var t: float = float(y) / SIZE
		var half: float = lerpf(SIZE * 0.34, 2.0, t)  # 아래로 갈수록 좁아짐
		for x in SIZE:
			if y > SIZE * 0.14 and absf(x - cx) < half:
				img.set_pixel(x, y, fg)
	return img


## 둥근 블롭 (원형 실루엣).
func _blob(bg: Color, fg: Color) -> Image:
	var img := _new_img()
	img.fill(bg)
	var cx: float = SIZE * 0.5
	var cy: float = SIZE * 0.55
	var r: float = SIZE * 0.36
	for y in SIZE:
		for x in SIZE:
			var dx: float = x - cx
			var dy: float = (y - cy) * 1.15
			if dx * dx + dy * dy < r * r:
				img.set_pixel(x, y, fg)
	return img
