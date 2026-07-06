class_name Screens
extends RefCounted
## 화면 id → 씬 경로 레지스트리. SceneLoader와 테스트가 공유하는 단일 목록.

const MAIN_MENU := &"main_menu"
const CHARACTER_SELECT := &"character_select"
const RUN_MAP := &"run_map"
const BATTLE := &"battle"
const REWARD := &"reward"
const SHOP := &"shop"
const EVENT := &"event"
const REST := &"rest"
const RESULT := &"result"
const SETTINGS := &"settings"
const DECK_VIEW := &"deck_view"
const RECORDS := &"records"

const SCENE_PATHS: Dictionary = {
	MAIN_MENU: "res://scenes/menu/MainMenu.tscn",
	CHARACTER_SELECT: "res://scenes/menu/CharacterSelect.tscn",
	RUN_MAP: "res://scenes/map/RunMap.tscn",
	BATTLE: "res://scenes/battle/BattleScene.tscn",
	REWARD: "res://scenes/rewards/RewardScreen.tscn",
	SHOP: "res://scenes/shop/ShopScreen.tscn",
	EVENT: "res://scenes/events/EventScreen.tscn",
	REST: "res://scenes/rest/RestScreen.tscn",
	RESULT: "res://scenes/ui/ResultScreen.tscn",
	SETTINGS: "res://scenes/ui/SettingsScreen.tscn",
	DECK_VIEW: "res://scenes/ui/DeckViewScreen.tscn",
	RECORDS: "res://scenes/ui/RecordsScreen.tscn",
}
