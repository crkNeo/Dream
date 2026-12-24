extends Node
## 故事流程的自動檢查：三種選擇各走一次完整的第一晚，再驗第二晚和驚醒。
## 結果寫到 tests/output/result_story.txt，截圖存成 story_*.png。

const EXPECTED_CHECKS := 41
const OUT := "res://tests/output/"

var _lines: Array[String] = []
var _checked := 0
var _failed := 0
var _shop: Shop
var _room: TdRoom
var _went := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Story.is_testing = true
	Story.travelled.connect(func(path: String) -> void: _went = path)
	_test_lines()
	await _take_pictures()
	ShopView.is_instant = true
	for fate: DreamRecord.Fate in DreamRecord.Fate.values():
		await _test_night(fate)
	await _test_walls()
	await _test_input()
	if _checked != EXPECTED_CHECKS:
		_failed += 1
		_lines.append("[沒過] 應檢查 %d 項，只做了 %d 項" % [EXPECTED_CHECKS, _checked])
	_lines.append("結果：" + ("全部通過" if _failed == 0 else "有項目沒過（失敗 %d 項）" % _failed))
	var file := FileAccess.open(OUT + "result_story.txt", FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	get_tree().quit(0 if _failed == 0 else 1)


func _check(title: String, passed: bool, detail: String = "") -> void:
	_checked += 1
	if not passed:
		_failed += 1
	var tail := "" if detail == "" else "：" + detail
	_lines.append("[%s] %s%s" % ["過" if passed else "沒過", title, tail])


func _test_lines() -> void:
	var longest := 0
	var is_filled := true
	for scene: Array in StoryLines.all_scenes():
		var total := 0
		for line: StoryLines.Line in scene:
			total += line.text.length()
			is_filled = is_filled and line.text != ""
		longest = maxi(longest, total)
	_check("每段對話不超過 80 字", longest <= 80 and is_filled, "最長 %d 字" % longest)


func _open_shop() -> void:
	_close()
	_shop = (load(Story.SHOP) as PackedScene).instantiate() as Shop
	add_child(_shop)
	await _frames(4)


func _open_dream() -> void:
	_close()
	_room = (load(Story.DREAM) as PackedScene).instantiate() as TdRoom
	add_child(_room)
	_room.player.scripted = true
	while _room.is_building:
		await get_tree().process_frame
	await _frames(2)


func _close() -> void:
	for scene: Node in [_shop, _room]:
		if is_instance_valid(scene):
			remove_child(scene)
			scene.queue_free()
	_shop = null
	_room = null
	Feel.reset()


func _frames(count: int) -> void:
	for index: int in count:
		await get_tree().process_frame


func _until(is_done: Callable) -> bool:
	for index: int in 400:
		if is_done.call():
			return true
		await get_tree().process_frame
	return false


func _names(fate: DreamRecord.Fate) -> String:
	return DawnView.FATES[fate]


func _fell(enemy: TdEnemy) -> void:
	var hit := HitInfo.new()
	hit.amount = 99999.0
	enemy.receive(hit, Vector2.RIGHT)


## 整晚走一遍：開場、客人、單子、入夢、門、王、去留、天亮、第二晚。
func _test_night(fate: DreamRecord.Fate) -> void:
	var title := _names(fate)
	Story.reset()
	_went = ""
	await _open_shop()
	await _until(func() -> bool: return _shop.guest != null and not _shop.is_busy)
	await _shop.interact(&"board")
	var is_shut := not _shop.portal.is_open() and not _shop.spots().has(&"dream")
	is_shut = is_shut and Story.phase == Story.Phase.WAITING
	_shop.ticket.instant_answer = -1
	await _shop.interact(&"guest")
	var is_refused := Story.phase == Story.Phase.OFFERED and not _shop.portal.is_open()
	_check("%s：可以先不簽，再說一次話會再問" % title, is_refused and not _shop.is_busy)
	await _shop.interact(&"guest")
	var is_ready := Story.phase == Story.Phase.SLEEPING and _shop.guest.action == "sleep"
	is_ready = is_ready and Story.board.is_empty() and _shop.spots().has(&"dream")
	_check("%s：在櫃台簽當票，她睡著才開傳送門" % title, is_shut and is_ready)
	_shop.interact(&"dream")
	await _until(func() -> bool: return _went == Story.DREAM)
	await _open_dream()
	var player := _room.player
	var has_chase := player.skills[2] is SkillChase
	_check("%s：進夢時是委託模式，還沒有貼背追擊" % title, _room.story != null and not has_chase)
	if fate == DreamRecord.Fate.CLEARED:
		await _test_waking()
		player = _room.player
	_fell(_room.guard)
	player.place(_room.exit_marker.ground)
	_room.advance(0.016)
	await _until(func() -> bool: return _room.is_arena)
	_check("%s：地圖的門通往王" % title, _room.boss != null and not _room.finished)
	_went = ""
	_fell(_room.boss)
	player.place(_room.exit_marker.ground)
	_room.advance(0.016)
	await _until(func() -> bool: return _went == Story.SHOP)
	_check("%s：打倒王就帶著夢回鋪子" % title, Story.phase == Story.Phase.CHOOSING)
	await _open_shop()
	await _until(func() -> bool: return _shop.choice.visible)
	_shop.choice.close(fate)
	await _until(func() -> bool: return Story.night == 2 and _shop.guest != null)
	await _frames(3)
	var record := Story.records[0]
	var is_noted := record.client == "Ines" and record.fate == fate and record.night == 1
	_check("%s：記得誰的夢、怎麼處理、哪一晚" % title, is_noted and Story.records.size() == 1)
	match fate:
		DreamRecord.Fate.CLEARED:
			_check("清除：拿到錢和天賦點", Story.money == 120 and Story.talent_points == 1)
		DreamRecord.Fate.KEPT:
			var held := record.nights_held(Story.night)
			_check("收押：放上架子，算得出押了幾晚", Story.kept().size() == 1 and held == 1)
		DreamRecord.Fate.RETURNED:
			_check("歸還：拿到夜班鞋", Story.has_shoes and Story.kept().is_empty())
	var is_shut_again := not _shop.portal.is_open() and _shop.spots().has(&"seat")
	_check("%s：做完夢，傳送門關上" % title, is_shut_again and _shop.light() == "night")
	await _test_second(fate)


## 第二晚：熟客再來一次，之後散客單可以一直接。
func _test_second(fate: DreamRecord.Fate) -> void:
	await _until(func() -> bool: return not _shop.is_busy)
	await _shop.interact(&"guest")
	_check("%s：第二晚她又來過，牆上有散客單" % _names(fate), Story.board.size() == 3)
	await _shop.interact(&"board")
	_went = ""
	_shop.interact(&"dream")
	await _until(func() -> bool: return _went == Story.DREAM)
	await _open_dream()
	var player := _room.player
	if fate == DreamRecord.Fate.KEPT:
		_check("收押之後，E 是貼背追擊", player.skills[2] is SkillChase and player.spare.size() == 1)
	elif fate == DreamRecord.Fate.RETURNED:
		_test_shoes(player)
	if fate == DreamRecord.Fate.CLEARED:
		Story.wake_up()
		await _open_shop()
		await _until(func() -> bool: return not _shop.is_busy)
		var is_back := _shop.portal.is_open() and _shop.guest == null and _shop._chair_ticket.visible
		_check("散客單驚醒後，門還開著、票還在椅子上", is_back and Story.is_dreaming())
	Story.finish_dream(3)
	await _open_shop()
	await _until(func() -> bool: return _shop.choice.visible)
	_shop.choice.close(DreamRecord.Fate.KEPT)
	await _until(func() -> bool: return Story.phase == Story.Phase.FREE and not _shop.is_busy)
	await _shop.interact(&"board")
	var is_same := Story.night == 2 and Story.records.size() == 2
	is_same = is_same and Story.board.size() == 2 and _shop.portal.is_open()
	_check("%s：散客單做完還在同一晚，可以再接" % _names(fate), is_same)


## 揮打、技能、地上的黑影都要吃到鞋子的加成，下一招就沒有了。
func _test_shoes(player: TdPlayer) -> void:
	var foe := _room.guard
	foe.max_health = 9999.0
	foe.health = foe.max_health
	foe.place(player.ground + player.look * 30.0)
	player.tuning = player.tuning.duplicate() as PlayerTuning
	player.tuning.crit_base = 0.0
	player.stride = 0.5
	player._start_attack(0)
	player._strike(player.current_step())
	var plain := player.tuning.weapon_damage * player.current_step().power
	var is_even := is_equal_approx(foe.max_health - foe.health, plain * 1.5)
	is_even = is_even and player.stride == 0.0
	player._enter(TdPlayer.State.FREE)
	player.stride = 0.5
	player.skill_gap_left = 0.0
	player.press_skill(0)
	player._try_skill()
	is_even = is_even and is_equal_approx(player.skills[0].stride, 0.5)
	player._start_attack(0)
	var kept := player.skills[0].stride
	_check("夜班鞋：揮打和技能都更痛，下一招就歸零", is_even and kept == 0.5 and player.has_shoes)


## 真的送按鍵和搖桿進去，連按、慢慢推都不能出錯。
func _test_input() -> void:
	Story.reset()
	ShopView.is_instant = true
	Story.night = 2
	Story.phase = Story.Phase.FREE
	await _open_shop()
	await _until(func() -> bool: return not _shop.is_busy and Story.board.size() == 3)
	ShopView.is_instant = false
	_shop.hero.place(Vector2(158, 24))
	await _physics(3)
	for index: int in 8:
		_press(KEY_F)
		await _seconds(0.2)
	await _seconds(0.5)
	var is_kept := Story.job != null and Story.board.size() == 2
	_check("連按 F 不會把手上的單子蓋掉", is_kept, "牆上剩 %d 張" % Story.board.size())
	while _shop.talk.visible:
		_shop.talk.advance()
		await _frames(1)
	var asked := Commission.ines()
	_shop.choice.ask(asked)
	await _seconds(1.0)
	var path: Array[int] = []
	for tilt: float in [0.2, 0.5, 0.7, 0.9, 1.0, 0.8, 0.4, 0.1, 0.5, 0.9, 1.0, 0.1]:
		var stick := InputEventJoypadMotion.new()
		stick.axis = JOY_AXIS_LEFT_X
		stick.axis_value = tilt
		Input.parse_input_event(stick)
		await _frames(2)
		if path.is_empty() or path.back() != _shop.choice.index:
			path.append(_shop.choice.index)
	_check("搖桿推一下只換一張卡", path == [-1, 0, 1] and ShopView.confirm_name() == "B", str(path))
	_press(KEY_D)
	await _frames(2)
	_press(KEY_F)
	await _frames(2)
	var is_open := _shop.choice.visible and _shop.choice.is_sure and _shop.choice.index == 2
	_press(KEY_F)
	await _frames(2)
	_check("三選一要按兩次才算數，按鍵名稱換回 F", is_open and not _shop.choice.visible)
	ShopView.is_instant = true


func _press(code: Key) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = is_down
		Input.parse_input_event(event)


func _physics(count: int) -> void:
	for index: int in count:
		await get_tree().physics_frame


## 睡意歸零：回到鋪子，單子還在，她還在睡。
func _test_waking() -> void:
	_went = ""
	var hit := HitInfo.new()
	hit.amount = 9999.0
	_room.player.receive(hit, Vector2.RIGHT)
	for index: int in 120:
		_room.advance(0.016)
	await _until(func() -> bool: return _went == Story.SHOP)
	await _open_shop()
	await _until(func() -> bool: return not _shop.is_busy)
	var is_asleep := _shop.guest != null and _shop.guest.action == "sleep"
	_check("驚醒後單子還在，可以再進去", is_asleep and Story.is_dreaming() and _shop.light() == "open")
	_went = ""
	_shop.interact(&"dream")
	await _until(func() -> bool: return _went == Story.DREAM)
	await _open_dream()


## 主角走不進家具，而且每個東西都走得到。
func _test_walls() -> void:
	Story.reset()
	await _open_shop()
	var hero := _shop.hero
	var is_solid := true
	for wall: Rect2 in hero.walls:
		is_solid = is_solid and not hero.can_stand(wall.get_center())
	_check("走不進家具裡", is_solid)
	var hits := ""
	var back: Array[Vector2] = [Shop.BY_SEAT]
	for route: Array in [
		[Shop.STREET] + Shop.WAY_IN, [Shop.GUEST_SPOT] + Shop.TO_ROOM,
		back + _shop.way_out(Shop.BY_SEAT), [Shop.GUEST_SPOT] + _shop.way_out(Shop.GUEST_SPOT),
		[Shop.BEHIND_COUNTER, Vector2(124, 156), Vector2(122, 100), Shop.DOORWAY, Shop.BY_PORTAL],
	]:
		for index: int in route.size() - 1:
			for part: int in 21:
				var at: Vector2 = (route[index] as Vector2).lerp(route[index + 1], part / 20.0)
				for wall: Rect2 in hero.walls:
					if wall.grow(3.0).has_point(at):
						hits = str(at.round())
	_check("客人和主角走的路不會穿過家具或牆", hits == "", hits)
	var seen: Dictionary[Vector2i, bool] = {}
	var queue: Array[Vector2i] = [Vector2i(Shop.BEHIND_COUNTER / 4.0)]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if seen.has(cell) or not hero.can_stand(Vector2(cell) * 4.0):
			continue
		seen[cell] = true
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			queue.append(cell + way)
	var missing := ""
	var all := _shop.spots()
	all[&"guest"] = Shop.GUEST_SPOT
	all[&"dream"] = Shop.PORTAL
	for spot: StringName in all:
		var is_near := false
		for cell: Vector2i in seen:
			is_near = is_near or (Vector2(cell) * 4.0).distance_to(all[spot]) < Shop.REACH - 8.0
		if not is_near:
			missing += "%s " % spot
	_check("每個東西都走得到", missing == "", missing)


# ---- 截圖 ----


func _take_pictures() -> void:
	Story.reset()
	await _open_shop()
	await _seconds(1.6)
	await _shot("1_my_ticket")
	_shop.ticket.close(0)
	await _seconds(0.2)
	while _shop.talk.visible:
		_shop.talk.advance()
		await _frames(1)
	await _until_seconds(func() -> bool: return _shop.guest != null, 8.0)
	await _seconds(1.2)
	_shop.hero.place(Vector2(180, 160))
	await _seconds(0.2)
	await _shot("2_guest_enters")
	await _until_seconds(func() -> bool: return not _shop.is_busy and _shop.guest != null, 8.0)
	_shop.hero.place(Shop.BEHIND_COUNTER)
	await _seconds(0.2)
	await _shot("3_shop")
	_shop.interact(&"guest")
	await _seconds(1.4)
	await _shot("4_talk_ines")
	for index: int in 6:
		_shop.talk.advance()
	await _seconds(1.2)
	await _shot("5_talk_keeper")
	while _shop.talk.visible:
		_shop.talk.advance()
		await _frames(1)
	await _seconds(1.0)
	await _shot("6_ticket")
	_shop.ticket.close(0)
	await _until_seconds(func() -> bool: return _shop.light() == "open", 8.0)
	_shop.hero.place(Vector2(88, 100))
	await _seconds(1.4)
	await _shot("7_door_open")
	Story.set_crisp(false)
	await _open_dream()
	await _seconds(2.2)
	await _shot("8_dream")
	Story.finish_dream(4)
	await _open_shop()
	await _seconds(1.2)
	_shop.choice.index = 2
	await _seconds(0.8)
	await _shot("9_choice")
	_shop.choice.close(DreamRecord.Fate.KEPT)
	await _until_seconds(func() -> bool: return _shop.talk.visible, 6.0)
	await _seconds(1.2)
	await _shot("10_after")
	await _finish_talk()
	await _until_seconds(func() -> bool: return _shop.dawn.visible, 9.0)
	await _seconds(3.2)
	await _shot("11_dawn")
	_shop.dawn.close(0)
	await _until_seconds(func() -> bool: return _shop.guest != null, 9.0)
	await _until_seconds(func() -> bool: return not _shop.is_busy, 9.0)
	await _seconds(0.3)
	await _shot("12_second_night")
	_shop.interact(&"guest")
	await _frames(3)
	await _finish_talk()
	await _until_seconds(func() -> bool: return not _shop.is_busy and _shop.guest == null, 9.0)
	_shop.hero.place(Vector2(158, 30))
	await _seconds(0.4)
	await _shot("13_board")
	_shop.interact(&"board")
	await _seconds(0.6)
	_shop.ticket.close(0)
	await _until_seconds(func() -> bool: return _shop.light() == "open", 6.0)
	_shop.hero.place(Vector2(92, 92))
	await _seconds(1.2)
	await _shot("14_ticket_on_chair")


func _finish_talk() -> void:
	while _shop.talk.visible:
		_shop.talk.advance()
		await _frames(1)


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _until_seconds(is_done: Callable, most: float) -> void:
	var left := most
	while left > 0.0 and not is_done.call():
		await get_tree().process_frame
		left -= get_process_delta_time()


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%sstory_%s.png" % [OUT, title])
