extends AscentTestCase
## 아트 배선 테스트: art_path → Texture2D 로드와 안전한 폴백.

func test_empty_path_returns_null() -> void:
	assert_null(ArtUtil.load_texture(""), "빈 경로는 null")


func test_missing_file_returns_null() -> void:
	assert_null(ArtUtil.load_texture("res://assets/art/does_not_exist.png"),
		"없는 파일은 null (충돌 없이 폴백)")


func test_valid_art_loads() -> void:
	# gen_placeholder_art 로 생성한 실제 파일.
	var tex: Texture2D = ArtUtil.load_texture("res://assets/art/cards/strike.png")
	assert_not_null(tex, "존재하는 아트는 Texture2D 로 로드")


func test_card_data_art_path_wired() -> void:
	var content := ContentIndex.new()
	content.load_dir(&"cards", "res://data/cards")
	var strike: CardData = content.get_entry(&"cards", &"atk_strike_basic") as CardData
	assert_not_null(strike, "일격 카드 로드")
	if strike == null:
		return
	assert_false(strike.art_path.is_empty(), "일격에 art_path 지정됨")
	assert_not_null(ArtUtil.load_texture(strike.art_path), "일격 아트 실제 로드 가능")
