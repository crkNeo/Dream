class_name TdStory
extends Node
## 為了委託而入夢時才有：地圖的門通往王的場地，打倒王就回鋪子，客人的聲音會飄進夢裡。

const BARK_TIME := 4.0
const FADE_TIME := 0.7

var room: TdRoom
var subtitle := ""
var subtitle_left := 0.0
## 變白的程度，換場時用。
var veil := 0.0
var found := 0
## 前一張地圖花了幾秒，限時的單子要算在一起。
var spent := 0.0
## 這趟撿到的裝備，出去時才放進木箱。
var loot: Dictionary[String, GearItem] = {}

var _said: Array[StringName] = []
var _is_leaving := false


func _init(host: TdRoom) -> void:
	room = host


func title() -> String:
	return "%s的夢" % room.job.client


func begin() -> void:
	veil = 1.0
	room.enemy_fell.connect(_on_enemy_fell)
	room.build(Story.job.map_seed)
	bark(&"start")


func bark(moment: StringName) -> void:
	# 只有主線的夢才聽得到聲音，而且每句只說一次。
	if not Story.job.is_main or moment in _said:
		return
	_said.append(moment)
	subtitle = StoryLines.bark(Story.job.client_id, moment)
	subtitle_left = BARK_TIME


func _process(delta: float) -> void:
	if room.is_building:
		return
	subtitle_left = maxf(subtitle_left - delta, 0.0)
	veil = move_toward(veil, 1.0 if _is_leaving else 0.0, delta / FADE_TIME)
	if not room.is_arena and room.map.is_seen(room.map.exit_cell):
		bark(&"guard")


func _on_enemy_fell(enemy: TdEnemy) -> void:
	if enemy == room.boss:
		bark(&"boss_down")
	elif not enemy.is_guard:
		bark(&"first_pack")


## 正在換場，畫面漸漸變白。
func is_leaving() -> bool:
	return _is_leaving


## 走進門。地圖的門通往王，王後面的門通往鋪子。
func pass_door() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	found += room.shards
	await _wait(FADE_TIME)
	if room.is_arena:
		Gear.collect(loot)
		Story.finish_dream(found)
		return
	spent += room.elapsed
	room.finished = false
	room.build_arena(Story.job.map_seed)
	room.boss.enraged.connect(bark.bind(&"enraged"))
	_is_leaving = false
	veil = 1.0
	bark(&"arena")


## 睡意歸零。撿到的碎屑和裝備留著。
func wake() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	Story.take_shards(found + room.shards)
	Gear.collect(loot)
	await _wait(FADE_TIME)
	Story.wake_up()


## 地圖做不出來：不能把人關在黑畫面裡，換個種子回鋪子。
func give_up() -> void:
	Story.job.map_seed += 1
	Story.wake_up()


func _wait(seconds: float) -> void:
	if not Story.is_testing:
		await get_tree().create_timer(seconds).timeout
