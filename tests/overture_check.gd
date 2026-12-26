class_name OvertureCheck
extends RefCounted
## 開場先當那隻王。由 story_runner 帶著跑，用八倍速讓引擎自己從頭演到標題。

const RunnerScript := preload("res://tests/story_runner.gd")
const FAST := 8

var run: RunnerScript
var show: TdOverture
var king: TdBossCoat
var him: TdPlayer


func _init(host: RunnerScript) -> void:
	run = host


func all() -> void:
	Engine.physics_ticks_per_second = 60 * FAST
	Engine.max_physics_steps_per_frame = 4 * FAST
	Engine.time_scale = FAST
	await _check_film()
	await _check_skip()
	await _check_keys()
	await _check_rounds()
	await _check_hold()
	await _check_longest()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	await _check_shop()


func _open() -> void:
	run._close()
	Story.reset()
	show = (load(Story.OVERTURE) as PackedScene).instantiate() as TdOverture
	show.is_scripted = true
	run.add_child(show)
	king = show.king
	him = show.room.player
	await _pass(func() -> bool: return show.stage == TdOverture.Stage.FIGHT, 5.0)


func _shut() -> void:
	run.remove_child(show)
	show.queue_free()
	Feel.reset()


## 等到某件事發生，回傳過了幾秒。超過 limit 就不等。
func _pass(is_done: Callable, limit: float) -> float:
	var steps := 0
	while steps < limit * 60.0 and not is_done.call():
		await run.get_tree().physics_frame
		steps += 1
	return steps / 60.0


func _wait(seconds: float) -> void:
	await _pass(func() -> bool: return false, seconds)


func _tap(action: StringName, on: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = on
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## 開頭漫畫：讓引擎自己從頭演到尾，每一頁都演到，最後接到玩家當大衣。
func _check_film() -> void:
	run._close()
	Story.reset()
	run._went = ""
	var film := (load(Story.PROLOGUE) as PackedScene).instantiate() as Prologue
	film.is_scripted = true
	film.waits_for_focus = false
	run.add_child(film)
	var seen: Array[int] = []
	var most_calls := 0
	var steps := 0
	while run._went == "" and steps < 110 * 60:
		if film.page not in seen:
			seen.append(film.page)
		most_calls = maxi(most_calls, film.calls())
		await run.get_tree().physics_frame
		steps += 1
	var seconds := steps / 60.0
	run._check(
		"開頭漫畫：每一頁照順序演完，接到你當那件大衣",
		run._went == Story.OVERTURE
			and seen.slice(0, Prologue.Page.DONE) == range(Prologue.Page.DONE),
		"%.0f 秒" % seconds
	)
	run._check("開頭漫畫：她打了七通", most_calls == StoryLines.RINGS)
	run.remove_child(film)
	film.queue_free()
	var used: Array[StringName] = []
	var is_readable := true
	for row: Array in Prologue.SAYS:
		var text := StoryLines.PROLOGUE[row[2]]
		var kind := row[3] as ComicWords.Kind
		# 說出來的話留到翻頁；心跳那一頁，長音斷了字就跟著走。
		var gone := Prologue.CUT if row[0] == Prologue.Page.LINE else Prologue.LASTS[row[0]]
		var left := gone - (row[1] as float)
		used.append(row[2] as StringName)
		is_readable = is_readable and left >= 1.4 + text.length() * 0.08
		is_readable = is_readable and left >= 0.8 + ComicWords.length_of(text, kind)
	run._check(
		"開頭漫畫：每句話都來得及讀，也沒有漏掉的",
		is_readable and used.size() == StoryLines.PROLOGUE.size()
	)


## 用真的按鍵：點一下不會跳，按住才會。
func _check_skip() -> void:
	run._went = ""
	var film := (load(Story.PROLOGUE) as PackedScene).instantiate() as Prologue
	film.waits_for_focus = false
	run.add_child(film)
	await _wait(1.0)
	_tap(&"interact", true)
	await _wait(0.4)
	_tap(&"interact", false)
	await _wait(1.0)
	run._check("開頭漫畫：手滑點到不會跳過", run._went == "" and film.skipped == 0.0)
	_tap(&"interact", true)
	await _pass(func() -> bool: return run._went != "", 3.0)
	_tap(&"interact", false)
	run._check("開頭漫畫：按住就跳過，直接當那件大衣", run._went == Story.OVERTURE)
	run.remove_child(film)
	film.queue_free()


## 用真的按鍵操作：走得動、三招都放得出來、打得到人、撞得碎病床。
func _check_keys() -> void:
	await _open()
	him.set_physics_process(false)
	show._bot.delay = 99.0
	var from := king.ground
	_tap(&"move_left", true)
	await _wait(0.4)
	_tap(&"move_left", false)
	run._check("開場：你就是那隻王，按方向鍵會走", from.distance_to(king.ground) > 20.0)
	var done: Array[bool] = []
	for key: StringName in TdBossCoat.KEYS:
		king.place(TdMap.cell_center(TdOverture.STAND))
		him.revive_at(king.ground + Vector2(-50, 0))
		him.max_health = 200.0
		him.health = 200.0
		him.set_physics_process(false)
		king.scripted = false
		_tap(key, true)
		await run.get_tree().physics_frame
		await run.get_tree().physics_frame
		_tap(key, false)
		king.scripted = true
		king.facing = Vector2.LEFT
		var did := king.move == TdBossCoat.KEYS[key]
		await _pass(func() -> bool: return king.move == TdBoss.Move.STALK, 3.0)
		done.append(did)
	king.scripted = false
	run._check("開場：左鍵揮開、右鍵踩下去、空白鍵撞過去", not false in done, str(done))
	him.revive_at(king.ground + Vector2(-60, 0))
	him.set_physics_process(false)
	king.scripted = true
	king.facing = Vector2.LEFT
	var before := him.health
	king.press(TdBoss.Move.SWEEP)
	await _wait(0.7)
	run._check("開場：揮開打得到提燈的人", him.health < before, "%.0f → %.0f" % [before, him.health])
	_check_beds()
	_shut()


func _check_beds() -> void:
	var bed: DreamSprite
	for child: Node in show.room.world.get_children():
		var thing := child as DreamSprite
		if thing != null and thing.spot != Vector2.INF and thing.kind.begins_with("car"):
			bed = thing
	var cell := TdMap.cell_of(bed.spot - Vector2.ONE)
	var was := show.room.map.type_at(cell)
	show._smash(bed.spot, 20.0)
	var now := show.room.map.type_at(cell)
	run._check(
		"開場：病床撞得碎，碎了就能走過去", was == DreamLayout.LOW and now == DreamLayout.FLOOR
	)


## 他倒了會再走回來，越來越會打。就算一直贏，最後還是會輸。
func _check_rounds() -> void:
	await _open()
	king.scripted = true
	var first := him.max_health
	him.receive(_hit(9999.0), Vector2.LEFT)
	await _pass(func() -> bool: return him.is_alive(), 4.0)
	run._check(
		"開場：提燈的人倒了，會從走廊那頭再走回來，而且更強",
		him.is_alive() and him.max_health > first and show.falls == 1
		and him.ground.distance_to(TdMap.cell_center(TdOverture.FAR)) < 40.0,
	)
	run._check(
		"開場：畫面上沒有夢裡的介面，也不說他是誰",
		not show.room.hud.minimap.visible and king.data.title == "你"
	)
	var seconds := await _pass(
		func() -> bool: return show.stage != TdOverture.Stage.FIGHT, 120.0
	)
	run._check(
		"開場：站著不動也會輸，不會卡在這裡",
		show.stage == TdOverture.Stage.FALL and king.health >= 1.0, "%.0f 秒" % seconds
	)
	_shut()


func _hit(amount: float) -> HitInfo:
	var hit := HitInfo.new()
	hit.amount = amount
	return hit


func _knock_out() -> void:
	king.receive(_hit(99999.0), Vector2.RIGHT)
	await _pass(func() -> bool: return show.stage == TdOverture.Stage.HOLD, 6.0)


## 按住：前十秒放不開，之後放開就停，秒數是玩家自己的。
func _check_hold() -> void:
	await _open()
	king.scripted = true
	await _knock_out()
	await _wait(1.0)
	run._check("開場：還沒按住之前，秒數不會跑", show.held == 0.0)
	show.is_held = true
	await _wait(3.0)
	show.is_held = false
	await _wait(2.0)
	run._check(
		"開場：前十秒放不開手", show.stage == TdOverture.Stage.HOLD, "%.1f 秒" % show.held
	)
	show.is_held = true
	await _pass(func() -> bool: return show.held >= 14.0, 12.0)
	show.is_held = false
	await _pass(func() -> bool: return show.stage != TdOverture.Stage.HOLD, 1.0)
	run._check(
		"開場：放開就停，記的是真的按住的秒數",
		absf(Story.held - 14.0) < 0.15 and show.stage == TdOverture.Stage.DROP,
		"%.1f 秒" % Story.held
	)
	run._went = ""
	var seconds := await _pass(func() -> bool: return run._went != "", 30.0)
	run._check(
		"開場：他穿上鞋走到她面前，出標題，再回鋪子",
		run._went == Story.SHOP and him.has_shoes and him.sheet == TdOverture.SHOES,
		"%.0f 秒" % seconds
	)
	_shut()


func _check_longest() -> void:
	await _open()
	king.scripted = true
	await _knock_out()
	show.is_held = true
	await _pass(func() -> bool: return show.stage != TdOverture.Stage.HOLD, 40.0)
	run._check("開場：一直按著，最多 28 秒", is_equal_approx(Story.held, 28.0))
	_shut()


## 秒數跟著存檔走，寫在第一晚的鞋上。
func _check_shop() -> void:
	Story.reset()
	Story.held = 17.3
	var packed := {}
	for field: StringName in Story.SAVED:
		packed[field] = Story.get(field)
	run._check("開場：秒數會存檔", packed.get(&"held") == 17.3)
	Story.reset()
	run._check("重來一次，秒數也歸零，會再演一次開場", Story.held == 0.0)
