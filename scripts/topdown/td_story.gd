class_name TdStory
extends Node
## 為了委託而入夢時才有：地圖的門通往王的場地，打倒王就回鋪子，客人的聲音會飄進夢裡。

const BARK_TIME := 4.0
const FADE_TIME := 0.7
## 離主角這麼近，王就在畫面裡。
const SIGHT := Vector2(290, 140)

var room: TdRoom
var subtitle := ""
var subtitle_left := 0.0
## 這句是誰說的。旁白是空的。
var speaker := &""
## 變白的程度，換場時用。
var veil := 0.0
var found := 0
## 前一張地圖花了幾秒，限時的單子要算在一起。
var spent := 0.0
## 這趟撿到的裝備，出去時才放進木箱。
var loot: Dictionary[String, GearItem] = {}

## 王停下來之後的那一段。沒停過就是空的。
var verdict: TdVerdict

var _said: Array[StringName] = []
var _is_leaving := false
var _terrain := 0


func _init(host: TdRoom) -> void:
	room = host


func title() -> String:
	return "%s的夢" % room.job.client


func begin() -> void:
	veil = 1.0
	room.enemy_fell.connect(_on_enemy_fell)
	if Story.job.client_id == TdHome.BROTHER:
		add_child(TdHome.create(room))
	_terrain = Story.job.map_seed
	if not Story.is_testing:
		Story.terrain = next_terrain(Story.terrain)
		_terrain = Story.terrain
	if Story.job.is_home:
		_meet_king()
		return
	room.build(_terrain)
	bark(&"start")


## 隨機換一張，而且四種路線不會連續兩次一樣。
static func next_terrain(last: int) -> int:
	return (last + randi_range(1, 3) + 4 * randi_range(0, 99999)) % 4000000


func bark(moment: StringName) -> void:
	# 只有主線的夢才聽得到聲音，而且每句只說一次。
	if not Story.job.is_main or moment in _said:
		return
	_said.append(moment)
	say(StoryLines.bark(Story.job.client_id, moment), Story.job.client_id)


func say(words: String, who: StringName = &"") -> void:
	subtitle = words
	speaker = who
	subtitle_left = BARK_TIME


## 王停下來了，還沒決定怎麼做，或話還沒說完。
func is_deciding() -> bool:
	return verdict != null and verdict.is_busy()


func _process(delta: float) -> void:
	# 單子結掉之後，場景還會多跑一格才換走。
	if room.is_building or Story.job == null:
		return
	subtitle_left = maxf(subtitle_left - delta, 0.0)
	# 演出接手的時候看不到字幕，等牠結束再說。
	var is_watching := room.is_arena and room.director == null and verdict == null
	if is_watching and Story.job.is_main and subtitle_left <= 0.0:
		_know_king()
	veil = move_toward(veil, 1.0 if _is_leaving else 0.0, delta / FADE_TIME)
	if not room.is_arena and room.map.is_seen(room.map.exit_cell):
		bark(&"guard")


func _on_enemy_fell(enemy: TdEnemy) -> void:
	if enemy != room.boss and not enemy.is_guard:
		bark(&"first_pack")


## 最後一夜「昨天的自己」會用到這場打法。
func _keep_tape() -> void:
	Story.tapes[String(Story.job.client_id)] = room.player.tape.pack(
		room.map.center, _terrain % 2 == 0
	)


func _on_king_stopped() -> void:
	_keep_tape()
	Story.job.fought = roundi(room.elapsed)
	room.quiet()
	subtitle_left = 0.0
	verdict = TdVerdict.create(room, room.boss)
	add_child(verdict)


## 正在換場，畫面漸漸變白。
func is_leaving() -> bool:
	return _is_leaving


## 走進門。地圖的門通往王，王後面的門通往鋪子。
func pass_door() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	Sounds.play(&"gate_in")
	found += room.shards
	await _wait(FADE_TIME)
	if room.is_arena:
		Gear.collect(loot)
		Story.finish_dream(found)
		return
	_meet_king()


func _meet_king() -> void:
	spent += room.elapsed
	room.finished = false
	room.build_arena(_terrain)
	room.boss.enraged.connect(bark.bind(&"enraged"))
	if TdVerdict.is_for(Story.job):
		room.boss.least_health = 1.0
		room.boss.stopped.connect(_on_king_stopped)
	_is_leaving = false
	veil = 1.0
	subtitle_left = 0.0


## 玩家開頭就是那件大衣，主角第一次看到牠要有反應，才不會像是漏掉了。
## 牠真的在畫面上才說，不然會洩漏牠躲在哪裡。說完才輪到客人。
func _know_king() -> void:
	var words := StoryLines.bark(Story.job.client_id, &"me")
	if words == "" or &"me" in _said:
		bark(&"arena")
	elif is_instance_valid(room.boss) and room.boss.is_shown():
		var away := (room.boss.position - room.player.position).abs()
		if away.x < SIGHT.x and away.y < SIGHT.y:
			_said.append(&"me")
			say(words, StoryLines.KEEPER)


## 夢的規則「終點就是起點」：畫面白一下，人又在起點。
func go_round() -> void:
	Sounds.play(&"gate_in")
	_is_leaving = true
	await _wait(FADE_TIME)
	_is_leaving = false
	veil = 1.0
	bark(&"again")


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
