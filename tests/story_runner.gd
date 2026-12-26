extends Node
## 故事流程的自動檢查：三種選擇各走一次完整的第一晚，再驗第二晚和驚醒。
## 結果寫到 tests/output/result_story.txt，截圖存成 story_*.png。

const EXPECTED_CHECKS := 292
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
	var place := "user://save.json"
	var mine := FileAccess.get_modified_time(place)
	# 還沒設 is_testing 之前就不能存，臨時的量測腳本常常忘了設。
	var is_safe := Story.save_path == ""
	Story.is_testing = true
	Story.travelled.connect(func(path: String) -> void: _went = path)
	# -- story、-- menus、-- gear、-- shelf、-- nights、-- jobs、-- verdict、
	# -- kings、-- late、-- overture 只跑一部分，可以同時跑。
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "story" in parts:
		await _test_story()
	if parts.is_empty() or "menus" in parts:
		await _test_menus()
	ShopView.is_instant = true
	if parts.is_empty() or "gear" in parts:
		await GearCheck.new(self).all()
	if parts.is_empty() or "shelf" in parts:
		await ShelfCheck.new(self).all()
	if parts.is_empty() or "nights" in parts:
		await NightCheck.new(self).all()
	if parts.is_empty() or "verdict" in parts:
		await VerdictCheck.new(self).rules()
	if parts.is_empty() or "kings" in parts:
		await VerdictCheck.new(self).kings()
	if parts.is_empty() or "late" in parts:
		await LateCheck.new(self).all()
	if parts.is_empty() or "overture" in parts:
		await OvertureCheck.new(self).all()
	if parts.is_empty() or "jobs" in parts:
		await JobCheck.new(self).all()
	var is_untouched := is_safe and FileAccess.get_modified_time(place) == mine
	_check("檢查不會碰到玩家的存檔", is_untouched and Story.save_path == "")
	if parts.is_empty() and _checked != EXPECTED_CHECKS:
		_failed += 1
		_lines.append("[沒過] 應檢查 %d 項，只做了 %d 項" % [EXPECTED_CHECKS, _checked])
	_lines.append("結果：" + ("全部通過" if _failed == 0 else "有項目沒過（失敗 %d 項）" % _failed))
	var title := "result_story%s.txt" % "_".join(PackedStringArray([""]) + parts)
	var file := FileAccess.open(OUT + title, FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	get_tree().quit(0 if _failed == 0 else 1)


func _test_story() -> void:
	_test_lines()
	await _take_pictures()
	ShopView.is_instant = true
	for card: int in 3:
		await _test_night(card as DreamRecord.Fate)
	await _test_walls()


func _test_menus() -> void:
	ShopView.is_instant = true
	await _test_input()
	await _test_upgrades()
	await _test_talents()
	await _test_links()
	await _test_save()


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


## 王停下來之後，快轉到選完、話說完。
func _pick_side(side: TdVerdict.Side) -> void:
	var verdict := _room.story.verdict
	for index: int in 3000:
		if not verdict.is_busy():
			return
		verdict.held = [false, false]
		verdict.held[side] = verdict.stage == TdVerdict.Stage.CHOICE and verdict._time > 0.1
		verdict.advance(0.02)
		_room.player.tick(0.02)
		if index % 200 == 0:
			await _frames(1)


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
	var is_basic := player.skills[0] is SkillTicket and player.skills[2] is SkillStamp
	is_basic = is_basic and player.skills[1] is SkillBell and player.spare.is_empty()
	_check("%s：進夢時是委託模式，只有三招基礎技能" % title, _room.story != null and is_basic)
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
	# 歸還是在王面前放下燈，清除和收押是先舉起燈。
	var is_spared := fate == DreamRecord.Fate.RETURNED
	await _pick_side(TdVerdict.Side.SPARE if is_spared else TdVerdict.Side.STRIKE)
	player.place(_room.exit_marker.ground)
	_room.advance(0.016)
	await _until(func() -> bool: return _went == Story.SHOP)
	_check("%s：選完就帶著夢回鋪子" % title, Story.phase == Story.Phase.CHOOSING)
	await _open_shop()
	if not is_spared:
		await _until(func() -> bool: return _shop.choice.visible)
		_shop.choice.close(fate)
	await _until(func() -> bool: return Story.night == 2 and _shop.guest != null)
	await _frames(3)
	var record := Story.records[0]
	var is_noted := record.client == "Ines" and record.fate == fate and record.night == 1
	_check("%s：記得誰的夢、怎麼處理、哪一晚" % title, is_noted and Story.records.size() == 1)
	match fate:
		DreamRecord.Fate.CLEARED:
			var is_paid := Story.money == 120 and Story.talent_points == 2
			# 結算上的「+2」和帳本上的要一樣。
			is_paid = is_paid and _shop.dawn.points == 2 and _shop.dawn.total == 2
			_check("清除：拿到錢和天賦點", is_paid)
		DreamRecord.Fate.KEPT:
			var held := record.nights_held(Story.night)
			_check("收押：放上架子，算得出押了幾晚", Story.kept().size() == 1 and held == 1)
		DreamRecord.Fate.RETURNED:
			_check("歸還：拿到夜班鞋", Story.worn[2].base.id == &"night_shoes" and Story.kept().is_empty())
	var is_shut_again := not _shop.portal.is_open() and _shop.spots().has(&"seat")
	_check("%s：做完夢，傳送門關上" % title, is_shut_again and _shop.light() == "night")
	await _test_second(fate)


## 第二晚：熟客再來一次，之後散客單可以一直接。
func _test_second(fate: DreamRecord.Fate) -> void:
	await _until(func() -> bool: return not _shop.is_busy)
	await _shop.interact(&"guest")
	_check("%s：第二晚她又來過，牆上有散客單" % _names(fate), plain_count() == 3)
	if fate == DreamRecord.Fate.KEPT:
		Links.equip(&"chase", 1)
	await _shop.interact(&"board")
	_went = ""
	_shop.interact(&"dream")
	await _until(func() -> bool: return _went == Story.DREAM)
	await _open_dream()
	var player := _room.player
	if fate == DreamRecord.Fate.KEPT:
		var is_on := player.skills[1] is SkillChase and player.skills.size() == 3
		_check("收押之後，貼背追擊可以裝到 Q", is_on and player.spare.is_empty())
	elif fate == DreamRecord.Fate.RETURNED:
		_test_shoes(player)
	if fate == DreamRecord.Fate.CLEARED:
		Story.wake_up()
		await _open_shop()
		await _until(func() -> bool: return not _shop.is_busy)
		var is_back := _shop.portal.is_open() and _shop._chair_ticket.visible
		is_back = is_back and _shop.guest_id == &"paul"
		_check("散客單驚醒後，門還開著、票還在椅子上", is_back and Story.is_dreaming())
	Story.finish_dream(3)
	await _open_shop()
	await _until(func() -> bool: return _shop.choice.visible)
	_shop.choice.close(DreamRecord.Fate.KEPT)
	await _until(func() -> bool: return Story.phase == Story.Phase.FREE and not _shop.is_busy)
	await _shop.interact(&"board")
	var is_same := Story.night == 2 and Story.records.size() == 2
	is_same = is_same and plain_count() == 2 and _shop.portal.is_open()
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
	player._strike(player.step_index, [])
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
	await _until(func() -> bool: return not _shop.is_busy and plain_count() == 3)
	ShopView.is_instant = false
	_shop.hero.place(Vector2(158, 24))
	await _physics(3)
	for index: int in 8:
		_press(KEY_F)
		await _seconds(0.2)
	await _seconds(0.5)
	var is_kept := Story.job != null and plain_count() == 2
	_check("連按 F 不會把手上的單子蓋掉", is_kept, "牆上剩 %d 張" % Story.board.size())
	await _finish_talk()
	var asked := Commission.main(&"ines")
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


## 改造台：真的按鍵去買，錢、級數、進夢後的傷害都要對。
func _test_upgrades() -> void:
	Story.reset()
	Story.night = 2
	Story.phase = Story.Phase.FREE
	await _open_shop()
	await _until(func() -> bool: return not _shop.is_busy)
	var is_locked := true
	_shop.interact(&"bench")
	is_locked = not _shop.upgrades.visible
	var record := DreamRecord.new()
	record.night = 2
	Story.records.append(record)
	Story.money = 120
	_shop.is_busy = false
	_shop.interact(&"bench")
	_check("做完第一個夢，改造台才能用", is_locked and _shop.upgrades.visible)
	await _seconds(0.5)
	_press(KEY_D)
	await _frames(2)
	for index: int in 3:
		_press(KEY_F)
		await _frames(2)
	# 40 加 60 是 100，剩 20 買不起第三次。
	var is_paid := Story.level_of(&"ticket") == 3 and Story.money == 20
	_check("強化要花錢，錢不夠就買不了", is_paid and Story.levels.size() == 1, "剩 %d 元" % Story.money)
	Story.money = 9999
	for index: int in 20:
		Story.upgrade(&"stamp")
	var spent := 9999 - Story.money
	_check("最高 10 級，滿了不會再扣錢", Story.level_of(&"stamp") == 10 and spent == 1080, "%d 元" % spent)
	Story.upgrade(Story.LANTERN)
	await _seconds(0.3)
	await _shot("16_upgrades")
	_press(KEY_ESCAPE)
	await _frames(3)
	_check("按 Esc 離開改造台，可以繼續走", not _shop.is_viewing() and not _shop.is_busy)
	await _test_lessons()
	Story.accept(Commission.main(&"ines"))
	await _open_dream()
	_check_powers(_room.player)


## 下排用按鍵選到放下燈的 Ines 那一招，半價學起來。
func _test_lessons() -> void:
	var fates := {
		&"ines": DreamRecord.Fate.RETURNED, &"paul": DreamRecord.Fate.CLEARED,
		&"theo": DreamRecord.Fate.KEPT,
	}
	for who: StringName in fates:
		var record := DreamRecord.new()
		record.client_id = who
		record.is_main = true
		record.fate = fates[who]
		record.night = 2
		Story.records.append(record)
	Story.money = 100
	_shop.interact(&"bench")
	await _seconds(0.5)
	for key: Key in [KEY_S, KEY_A, KEY_A, KEY_A]:
		_press(key)
		await _frames(2)
	var bench: UpgradeView = _shop.upgrades
	var is_right := bench.id_of(bench.index) == &"chase" and "半價" in bench.words()
	await _shot("16_lessons")
	_press(KEY_F)
	await _frames(2)
	_press(KEY_F)
	await _frames(2)
	is_right = is_right and Story.learned == [&"chase"] and Story.money == 10
	_press(KEY_W)
	await _frames(2)
	is_right = is_right and bench.index == 0
	_press(KEY_ESCAPE)
	await _frames(3)
	_check("改造台下排學得到錯過的招，放下燈半價，不會買兩次", is_right, "剩 %d 元" % Story.money)
	Story.records.resize(1)
	Story.learned.clear()


func _check_powers(player: TdPlayer) -> void:
	player.tuning = player.tuning.duplicate() as PlayerTuning
	player.tuning.crit_base = 0.0
	var foe := _room.guard
	foe.max_health = 9999.0
	foe.health = foe.max_health
	foe.place(player.ground + player.look * 30.0)
	player._start_attack(0)
	player._strike(player.step_index, [])
	var swing := foe.max_health - foe.health
	var found: Array[float] = []
	for skill: Skill in player.skills:
		skill.data = skill.data.duplicate() as SkillData
		skill.data.crit_base = 0.0
		found.append(skill.make_hit().amount)
	# 武器 20：揮打 2 級、當票 3 級、鈴沒升、印章 10 級。
	var is_right := is_equal_approx(swing, 20.8) and is_equal_approx(found[0], 9.6)
	is_right = is_right and is_equal_approx(found[1], 18.0) and is_equal_approx(found[2], 76.0)
	_check("強化過的技能，進夢後真的更痛", is_right, "%.1f %s" % [swing, found])


## 帳本：真的按鍵去點，順序、點數、洗點都要對。
func _test_talents() -> void:
	Story.reset()
	Story.night = 2
	Story.phase = Story.Phase.FREE
	var record := DreamRecord.new()
	Story.records.append(record)
	Story.talent_points = 6
	Story.money = 50
	await _open_shop()
	await _until(func() -> bool: return not _shop.is_busy)
	# 有點數沒用才浮著記號，過場時不出現。
	_shop.near = &""
	var is_calm := _shop._overlay.is_marked()
	_shop.is_busy = true
	is_calm = is_calm and not _shop._overlay.is_marked()
	_shop.is_busy = false
	Story.talent_points = 0
	is_calm = is_calm and not _shop._overlay.is_marked()
	Story.talent_points = 6
	_shop.interact(&"ledger")
	await _seconds(0.5)
	for index: int in 3:
		_press(KEY_F)
		await _frames(2)
	is_calm = is_calm and Story.talent_points == 6 and _shop.ledger.index == TalentView.NONE
	_press(KEY_W)
	await _frames(2)
	_press(KEY_F)
	await _frames(2)
	is_calm = is_calm and Story.talents.taken == [&"fear_0"] and Story.talent_points == 5
	_check("帳本有記號，連按 F 不會亂花天賦點，選了才會點", is_calm, str(Story.talents.taken))
	# 核心要再 4 點：過路、過路、小點、核心。中點在旁邊，路不一樣。
	var is_ordered := Story.talents.path_to(&"fear_10").size() == 4
	is_ordered = is_ordered and Story.talents.path_to(&"wake_10").size() == 5
	is_ordered = is_ordered and Story.talents.path_to(&"desire_1").size() == 2
	Story.talent_points = 3
	is_ordered = is_ordered and not Story.talents.take(&"fear_10") and Story.talent_points == 3
	Story.talent_points = 5
	is_ordered = is_ordered and Story.talents.take(&"fear_10") and Story.talent_points == 1
	is_ordered = is_ordered and Story.talents.total(&"vision") == 10.0
	is_ordered = is_ordered and Story.talents.path_to(&"repeat_1").size() == 2
	_check("遠的節點會把路上的一起點，相鄰方向走得過去", is_ordered, str(Story.talents.taken))
	# 最遠的核心和中點都走得到，而且步數固定，斷一條路就會變。
	var steps := 0
	for node: TalentData in Talents.TREE.nodes:
		var alone := Talents.new()
		var walk := alone.path_to(node.id)
		steps += walk.size() if walk.size() > 0 else 100
	Story.talent_points = 0
	_shop.ledger._select(0)
	_shop.ledger._select(Talents.TREE.nodes.find(Talents.TREE.find(&"omen_10")))
	var is_free := Story.talents.gain(false, DreamRecord.Fate.CLEARED) == 1
	_check("60 個節點都走得到，散客一律 1 點", steps == 210 and is_free, "%d 步" % steps)
	Story.talent_points = 1
	# 用鍵盤選好之後，滑鼠抖一下不能搶走。
	var slide := InputEventMouseMotion.new()
	slide.position = TalentView.CENTER
	_press(KEY_W)
	await _frames(2)
	var chosen := _shop.ledger.index
	_shop.ledger.handle(slide)
	slide.position += Vector2(3, 0)
	_shop.ledger.handle(slide)
	# 搖桿放著會飄，不能把滑鼠又鎖起來。
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.02
	_shop.ledger.handle(drift)
	var is_steady := _shop.ledger.index == chosen
	slide.position += Vector2(5, 0)
	_shop.ledger.handle(slide)
	is_steady = is_steady and _shop.ledger.index == TalentView.WASH
	# 搖桿推著不放只走一步，斜的就是斜的。
	InputSetup.using_pad = true
	ShopView._is_stick_ready = true
	Input.action_press("move_right", 0.8)
	Input.action_press("move_down", 0.8)
	await _seconds(0.3)
	is_steady = is_steady and Talents.TREE.nodes[_shop.ledger.index].id == &"omen_0"
	Input.action_release("move_right")
	Input.action_release("move_down")
	InputSetup.using_pad = false
	await _frames(2)
	_check("滑鼠抖動不搶選擇，搖桿斜推走一步", is_steady, str(_shop.ledger.index))
	var reached: Dictionary[int, bool] = {}
	var queue: Array[int] = [TalentView.WASH]
	while not queue.is_empty():
		var now: int = queue.pop_back()
		if reached.has(now):
			continue
		reached[now] = true
		_shop.ledger.index = now
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			queue.append(_shop.ledger._next(way))
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_UP
	pad.pressed = true
	var is_pad := ShopView.way_of(pad) == Vector2.UP
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	is_pad = is_pad and ShopView.way_of(pad) == Vector2.DOWN
	var is_full := is_pad and reached.size() == Talents.TREE.nodes.size() + 1
	_check("只用方向鍵或十字鍵，每個節點都選得到", is_full, "%d 個" % reached.size())
	var far := Talents.TREE.find(&"repeat_7")
	_shop.ledger._select(Talents.TREE.nodes.find(far))
	await _seconds(0.3)
	await _shot("18_talents")
	_shop.ledger._select(TalentView.WASH)
	_press(KEY_F)
	await _frames(2)
	var is_washed := Story.talents.taken.size() == 5
	_press(KEY_F)
	await _frames(2)
	is_washed = is_washed and Story.talents.taken.is_empty() and Story.talent_points == 6
	_check("洗點要按兩次，花 30 元，點數全退", is_washed and Story.money == 20)
	_press(KEY_ESCAPE)
	await _frames(3)
	Story.talents.take(&"wake_1")
	Story.accept(Commission.main(&"ines"))
	await _open_dream()
	var is_worn := _room.player.max_health == 116.0 and _room.player.health == 116.0
	is_worn = is_worn and _room.player.talents.taken == Story.talents.taken
	# 清除主線該給 2 點，只剩 1 格就只給 1 點。點過的也要算進「40／40」。
	Story.talent_points = Talents.TREE.cap - 1 - Story.talents.taken.size()
	var dawn := DawnView.new()
	dawn.show_result(Story.settle(DreamRecord.Fate.CLEARED))
	is_worn = is_worn and dawn.points == 1 and dawn.total == Talents.TREE.cap
	Story.accept(Commission.main(&"ines"))
	dawn.show_result(Story.settle(DreamRecord.Fate.CLEARED))
	is_worn = is_worn and dawn.points == 0 and dawn.total == Talents.TREE.cap
	dawn.free()
	_check("天賦帶得進夢裡，點數有上限", is_worn and not _shop_is_viewing())


## 牆上一般的散客單，不算補技能的那幾張。
func plain_count() -> int:
	return Story.board.filter(
		func(job: Commission) -> bool: return Links.skill_of(job.gift) == null
	).size()


func _shop_is_viewing() -> bool:
	return is_instance_valid(_shop) and _shop.is_viewing()


## 架子：收押散客拿到輔助，真的按鍵去接，再帶進夢裡。
func _test_links() -> void:
	Story.reset()
	Story.night = 2
	Story.phase = Story.Phase.FREE
	Story.refill_board()
	var gifts: Dictionary[StringName, bool] = {}
	for index: int in 4:
		for ticket: Commission in Story.board:
			if Links.skill_of(ticket.gift) == null:
				gifts[ticket.gift] = true
		Story.accept(Story.board[0])
		var view := ChoiceView.new()
		view.job = Story.job
		var title := Links.find(Story.job.gift).title
		if title not in view.texts(DreamRecord.Fate.KEPT)[1]:
			gifts[&"不符"] = true
		view.free()
		Story.settle(DreamRecord.Fate.KEPT)
		Story.refill_board()
	var kinds: Dictionary[StringName, bool] = {}
	for gem: DreamRecord in Links.gems():
		kinds[gem.gift] = true
	_check("收押 4 張散客，拿到 4 種輔助", kinds.size() == 4 and gifts.size() == 4, str(kinds.keys()))
	Story.accept(Story.board[0])
	Story.settle(DreamRecord.Fate.KEPT)
	await _open_shop()
	await _until(func() -> bool: return not _shop.is_busy)
	_shop.interact(&"shelf")
	await _seconds(0.5)
	# 第一顆接到當票，再走到第二顆，也接到當票。
	for key: Key in [KEY_F, KEY_D, KEY_F, KEY_D, KEY_F, KEY_D, KEY_F]:
		_press(key)
		await _frames(2)
	var gems := Links.gems()
	var is_right := gems[0].linked == &"ticket" and gems[1].linked == &"ticket"
	_check("在架子上按鍵就能把輔助接到招式", is_right, "%s %s" % [gems[0].linked, gems[1].linked])
	# 第三顆會滿；第五顆和其中一顆一樣，不能接在同一招。
	is_right = not Links.toggle(gems[2], &"ticket") and Links.refusal(gems[2], &"chase") != ""
	var twin := gems.filter(func(gem: DreamRecord) -> bool: return gem.gift == gems[4].gift)
	is_right = is_right and twin.size() == 2 and Links.toggle(twin[0], &"bell")
	is_right = is_right and not Links.toggle(twin[1], &"bell") and Links.toggle(twin[1], &"stamp")
	is_right = is_right and Links.toggle(twin[1], &"stamp") and twin[1].linked == &""
	_check("一招最多 2 顆，不能重複，拆得下來", is_right)
	await _check_rack_pointer()
	for gem: DreamRecord in gems:
		gem.linked = &""
	Links.toggle(gems[0], &"lantern")
	Links.toggle(gems[1], &"bell")
	Links.toggle(gems[2], &"bell")
	await _seconds(0.3)
	await _shot("19_links")
	_press(KEY_ESCAPE)
	await _frames(2)
	_press(KEY_ESCAPE)
	await _frames(3)
	is_right = not _shop.rack.visible
	Story.accept(Story.board[0])
	await _open_dream()
	var player := _room.player
	is_right = is_right and player.links_of(&"bell").all.size() == 2
	is_right = is_right and player.links_of(&"lantern").all == [Links.find(gems[0].gift)]
	_check("接好的輔助帶得進夢裡", is_right and player.links_of(&"stamp").all.is_empty())


## 架子用滑鼠也接得上；挑招式時取消只退一步；讀檔會拆掉接錯的。
func _check_rack_pointer() -> void:
	var rack := _shop.rack
	var gem := Links.gems()[3]
	gem.linked = &""
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = rack._cell_box(Story.kept().find(gem)).get_center()
	rack.handle(click)
	var is_right := rack.is_placing
	_press(KEY_ESCAPE)
	await _frames(2)
	is_right = is_right and rack.visible and not rack.is_placing
	rack.handle(click)
	click.position = rack._skill_box(0).get_center()
	rack.handle(click)
	is_right = is_right and gem.linked == Links.skills()[0]
	gem.linked = &"沒有這招"
	Links.tidy()
	_check("架子能用滑鼠接，取消只退一步，接錯的會拆掉", is_right and gem.linked == &"")


## 存檔：每個階段都存了再讀。用自己的檔名，不會碰到玩家的存檔。
func _test_save() -> void:
	var path := "user://test_save.json"
	_clear_saves(path)
	Story.save_path = path
	Story.reset()
	_check("沒有存檔就從頭開始", not Story.load_game())
	Story.offer(Commission.main(&"ines"))
	Story.reset()
	var is_kept := Story.load_game() and Story.phase == Story.Phase.OFFERED
	is_kept = is_kept and Story.offered.client_id == &"ines" and Story.offered.map_seed == 11
	Story.accept(Story.offered)
	Story.take_shards(5)
	Story.wake_up()
	Story.reset()
	is_kept = is_kept and Story.load_game() and Story.is_dreaming() and Story.shards == 5
	is_kept = is_kept and Story.job.taken == 5 and Story.job.is_main and not Story.just_woke
	Story.finish_dream(5)
	Story.reset()
	is_kept = is_kept and Story.load_game() and Story.phase == Story.Phase.CHOOSING
	_check("每個階段關掉再開，都接得回去", is_kept)
	Story.settle(DreamRecord.Fate.CLEARED)
	Story.reset()
	is_kept = Story.load_game() and Story.night == 2 and Story.phase == Story.Phase.FREE
	is_kept = is_kept and Story.fate_of(&"ines") == DreamRecord.Fate.CLEARED and Story.money == 120
	_check("天亮前關掉，錢還在，直接到第二晚", is_kept and Story.talent_points == 2)
	Story.refill_board()
	Story.upgrade(&"bell")
	Story.talents.take(&"fear_0")
	var before := Story.board.map(func(job: Commission) -> String: return job.note)
	Story.reset()
	is_kept = Story.load_game() and Story.level_of(&"bell") == 2 and Story.money == 80
	is_kept = is_kept and Story.talents.taken == [&"fear_0"] and Story.talent_points == 1
	var after := Story.board.map(func(job: Commission) -> String: return job.note)
	_check("技能級數、天賦和牆上的單子都記得", is_kept and before == after and after.size() == 3)
	_test_bad_saves(path)
	Story.save()
	await _check_start(path)
	_clear_saves(path)
	Story.save_path = ""


## 壞掉、內容不對、寫到一半、太新的存檔。
func _test_bad_saves(path: String) -> void:
	var good := FileAccess.get_file_as_string(path)
	var is_kept := true
	var wrong_money := good.replace("80", "\"abc\"")
	var wrong_phase := good.replace("\"phase\": 5", "\"phase\": 99")
	for bad: String in ["{ 寫到一半", wrong_money, wrong_phase]:
		is_kept = is_kept and bad != good
		_put(path, bad)
		_put(path + ".bak", good)
		Story.reset()
		is_kept = is_kept and Story.load_game() and Story.money == 80
	_check("存檔壞掉或內容不對，改讀上一次的那份", is_kept and _tails(path, ".broken").size() == 3)
	_put(path + ".tmp", good.replace("80", "81"))
	_put(path + ".bak", good)
	Story.reset()
	is_kept = Story.load_game() and Story.money == 81 and FileAccess.file_exists(path)
	_check("換名字之前就關掉，也讀得到最新的", is_kept and not FileAccess.file_exists(path + ".tmp"))
	var newer := good.replace("\"version\": 1", "\"version\": 2")
	_put(path, newer)
	Story.reset()
	is_kept = not Story.load_game() and Story.is_too_new and newer != good
	is_kept = is_kept and FileAccess.get_file_as_string(path) == newer
	_check("比較新的存檔不硬讀，也不動它", is_kept)
	_put(path, good)
	Story.load_game()
	Story.accept(Story.board[0])
	Story.settle(DreamRecord.Fate.KEPT)
	Links.toggle(Links.gems()[0], &"bell")
	var held := Links.gems()[0].gift
	Story.reset()
	is_kept = Story.load_game() and Links.on(&"bell").size() == 1
	is_kept = is_kept and Links.gems()[0].gift == held
	# 這一版之前的存檔：收押的散客沒寫裡面是什麼。
	var old := FileAccess.get_file_as_string(path).replace("\"gift\"", "\"old\"")
	_put(path, old.replace("\"linked\"", "\"was\""))
	Story.reset()
	is_kept = is_kept and Story.load_game() and Links.gems().size() == 1
	is_kept = is_kept and Story.board[0].gift != &"" and Links.on(&"bell").is_empty()
	_check("輔助和接法會存檔，舊存檔會補上", is_kept)
	_put(path, good.replace("\"fear_0\"", "\"fear_2\""))
	Story.reset()
	is_kept = Story.load_game() and Story.talents.taken.is_empty() and Story.talent_points == 2
	_check("天賦的路斷了或改掉了，點數會退回來", is_kept)
	_put(path, good)
	Story.load_game()


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## 同一個存檔旁邊，名稱含有某段字的檔案。
func _tails(path: String, part: String) -> Array[String]:
	var found: Array[String] = []
	for title: String in DirAccess.get_files_at("user://"):
		if title.begins_with(path.get_file()) and (part == "" or title.contains(part)):
			found.append("user://" + title)
	return found


## 開遊戲的畫面：繼續接得上，重來要按兩次，舊的進度會收起來。
func _check_start(path: String) -> void:
	Story.reset()
	Story.is_started = false
	await _open_shop()
	await _seconds(0.6)
	await _shot("17_start")
	var is_asked := _shop.start.visible and Story.night == 2
	_press(KEY_F)
	await _until(func() -> bool: return not _shop.is_busy)
	is_asked = is_asked and Story.night == 2 and Story.phase == Story.Phase.FREE
	await _open_shop()
	await _frames(3)
	is_asked = is_asked and not _shop.start.visible
	Story.is_started = false
	await _open_shop()
	await _seconds(0.6)
	_press(KEY_D)
	await _frames(2)
	_press(KEY_F)
	await _frames(2)
	is_asked = is_asked and _shop.start.visible and FileAccess.file_exists(path)
	_press(KEY_F)
	await _until(func() -> bool: return Story.phase == Story.Phase.WAITING)
	var is_new := Story.night == 1 and Story.records.is_empty() and Story.levels.is_empty()
	_check("開遊戲先問要不要接著玩，重來要按兩次", is_asked and is_new)
	# 只剩備份時重來，備份也要收起來，不能刪掉。
	DirAccess.rename_absolute(path, path + ".bak")
	SaveFile.shelve(path)
	is_new = _tails(path, ".old").size() == 2 and _tails(path, ".bak").is_empty()
	_check("重來兩次，兩份舊進度都留著", is_new)


func _clear_saves(path: String) -> void:
	for found: String in _tails(path, ""):
		DirAccess.remove_absolute(found)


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
	await _until_seconds(func() -> bool: return _shop.talk.visible, 6.0)
	await _seconds(1.4)
	await _shot("0_wake_up")
	await _finish_talk()
	await _until_seconds(func() -> bool: return _shop.ticket.visible, 6.0)
	await _seconds(0.8)
	await _shot("1_my_ticket")
	_shop.ticket.close(0)
	await _until_seconds(func() -> bool: return _shop.talk.visible, 6.0)
	await _finish_talk()
	# 燈沒點之前，鋪子是暗的，只碰得到燈，也不會有人來。
	await _seconds(2.0)
	await _shot("1b_dark_shop")
	var is_right := _shop.guest == null and _shop.near == &"lamp" and _shop.spots().size() == 1
	_press(KEY_F)
	await _until_seconds(func() -> bool: return _shop.guest != null, 8.0)
	is_right = is_right and _shop.is_lit and _shop.modulate == Color.WHITE
	_check("第一晚：把燈點亮，客人才進門", is_right, str(_shop.near))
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
	for index: int in 2:
		_shop.talk.advance()
	await _seconds(1.2)
	await _shot("5_talk_keeper")
	while not _shop.ticket.visible:
		await _finish_talk()
		await get_tree().physics_frame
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
	await _until_seconds(func() -> bool: return _shop.talk.visible, 6.0)
	await _finish_talk()
	await _until_seconds(func() -> bool: return _shop.choice.visible, 6.0)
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
		await get_tree().physics_frame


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
