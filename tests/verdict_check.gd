class_name VerdictCheck
extends RefCounted
## 主線的王停下來、按住二選一。由 story_runner 帶著跑，借它的鋪子和夢。

const RunnerScript := preload("res://tests/story_runner.gd")
const PATH := "user://verdict_check.json"
const STEP := 1.0 / 60.0

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer
var king: TdBoss
var verdict: TdVerdict


func _init(host: RunnerScript) -> void:
	run = host


func all() -> void:
	await rules()
	await kings()


## 每隻王輪一遍，最花時間，所以分開跑。
func kings() -> void:
	await _check_others()
	await _check_hiding()
	await _check_every_move()


func rules() -> void:
	await _check_stop()
	await _check_hold()
	await _check_spare()
	await _check_strike()
	await _check_after()
	await _check_trade()
	await _check_places()
	await _check_casts()
	await _check_real_keys()


## 直接開到王面前，其他都由這裡一格一格推。
func _enter(who: StringName = &"ines", as_main := true) -> void:
	Story.reset()
	Story.job = Commission.main(who)
	Story.job.is_main = as_main
	Story.phase = Story.Phase.SLEEPING
	await run._open_dream()
	room = run._room
	hero = room.player
	await room.story.pass_door()
	king = room.boss
	hero.place(king.ground + Vector2(70, 20))
	room.set_physics_process(false)
	hero.set_physics_process(false)
	king.set_physics_process(false)
	king._enter(TdEnemy.State.APPROACH)


func _hit(amount: float) -> bool:
	var hit := HitInfo.new()
	hit.amount = amount
	return king.receive(hit, Vector2.RIGHT)


func _stop_king() -> void:
	_hit(99999.0)
	verdict = room.story.verdict
	if verdict != null:
		verdict.set_physics_process(false)


func _tick(seconds: float) -> void:
	for index: int in ceili(seconds / STEP):
		verdict.advance(STEP)
		hero.tick(STEP)
		if is_instance_valid(king) and not king.is_queued_for_deletion():
			king.tick(STEP)


func _to_choice() -> void:
	for index: int in 1200:
		if verdict.stage == TdVerdict.Stage.CHOICE:
			return
		_tick(STEP)


func _check_stop() -> void:
	await _enter()
	for index: int in 90:
		hero.tick(STEP)
	king._begin(TdBoss.Move.STOMP)
	king.tick(STEP)
	king.add_panic(5, 400.0)
	var blow := king._hazards.size()
	_stop_king()
	var is_right := blow == 1 and king.has_stopped and king.is_alive() and king.health == 1.0
	is_right = is_right and king._hazards.is_empty() and king.panic_count() == 0
	is_right = is_right and king not in hero.living_enemies()
	run._check("王剩最後一點血停下來，招式收掉", is_right, "剩 %.0f" % king.health)
	is_right = not _hit(500.0)
	king.hurt_quietly(500.0)
	hero.press_attack()
	_tick(0.3)
	hero.press_attack()
	hero.press_skill(0)
	_tick(0.4)
	is_right = is_right and king.health == 1.0 and hero.state == TdPlayer.State.FREE
	var hurt := HitInfo.new()
	hurt.amount = 50.0
	is_right = is_right and not hero.receive(hurt, Vector2.RIGHT) and hero.health == hero.max_health
	run._check("停住之後打不到牠，牠和場上的東西也傷不到人", is_right)
	is_right = (Story.tapes.get("ines", []) as Array).size() > 0
	await run._frames(2)
	is_right = is_right and room.get_tree().get_nodes_in_group(TdChaser.GROUP).is_empty()
	run._check("王一停下來就留下影帶，跟蹤的人也不追了", is_right)


## 說話時就按著的不算、放開會退回去、兩邊一起按不會前進。
func _check_hold() -> void:
	await _enter()
	_stop_king()
	verdict.held = [true, false]
	_to_choice()
	var is_right := verdict.guest != null and verdict._lines.is_empty()
	_tick(1.5)
	is_right = is_right and verdict.parts[0] == 0.0 and verdict.picked < 0
	verdict.held = [true, true]
	_tick(0.1)
	verdict.held = [true, false]
	_tick(0.1)
	verdict.held = [true, true]
	_tick(0.5)
	is_right = is_right and verdict.parts[0] == 0.0 and verdict.parts[1] > 0.4
	run._check("說話時就按著的不算，也不會擋住另一邊", is_right)
	verdict.held = [false, false]
	_tick(0.1)
	verdict.held = [true, false]
	_tick(0.8)
	var most := verdict.parts[0]
	var bright := hero.glow
	is_right = most > 0.7 and bright > 1.2 and king.action == "cower"
	verdict.held = [false, false]
	_tick(0.5)
	is_right = is_right and verdict.parts[0] == 0.0 and is_equal_approx(hero.glow, 1.0)
	verdict.held = [false, true]
	_tick(0.8)
	is_right = is_right and hero.glow < 0.4 and king.action == "bar" and king.grip > 0.7
	verdict.held = [false, false]
	_tick(0.5)
	is_right = is_right and verdict.picked < 0 and king.grip == 0.0
	verdict.held = [true, true]
	_tick(2.0)
	is_right = is_right and verdict.picked < 0
	run._check("沒按滿就放開會恢復原狀，兩邊一起按也不算", is_right, "%.2f" % most)
	verdict.held = [false, false]
	_tick(20.0)
	run._check("不按就一直等", verdict.stage == TdVerdict.Stage.CHOICE)


func _pick(side: int) -> void:
	_stop_king()
	_to_choice()
	verdict.held = [false, false]
	_tick(0.1)
	verdict.held[side] = true
	_tick(1.1)
	verdict.held = [false, false]


func _check_spare() -> void:
	await _enter()
	var story := room.story
	story._said.clear()
	king._hidden = 1.0
	story._process(5.0)
	var is_heard := story.subtitle_left == 0.0
	king._hidden = 0.0
	story._process(0.0)
	is_heard = is_heard and "大衣" in story.subtitle and story.speaker == StoryLines.KEEPER
	story._process(5.0)
	is_heard = is_heard and "快點" in story.subtitle and story.speaker == &"ines"
	run._check("第一晚：看得到那件大衣，主角才說好像穿過，再輪到 Ines", is_heard, story.subtitle)
	_pick(TdVerdict.Side.SPARE)
	var is_right := king.is_alive() and Story.job.verdict == Commission.Verdict.SPARED
	is_right = is_right and not room.exit_marker.is_open and room.kills == 0 and hero.glow < 0.2
	hero.place(room.exit_marker.ground)
	room.advance(STEP)
	is_right = is_right and not room.finished
	hero.place(king.ground + Vector2(70, 20))
	_tick(20.0)
	is_right = is_right and verdict.stage == TdVerdict.Stage.DONE and room.exit_marker.is_open
	is_right = is_right and king.is_alive() and not room._loot.is_empty()
	run._check("放下燈：王沒有倒，話說完門才開，戰利品照掉", is_right)
	run._went = ""
	hero.place(room.exit_marker.ground)
	room.advance(STEP)
	await run._until(func() -> bool: return run._went == Story.SHOP)
	Story.save_path = PATH
	Story.save()
	Story.job.verdict = 0
	is_right = Story.load_game() and Story.job.verdict == Commission.Verdict.SPARED
	run._clear_saves(PATH)
	Story.save_path = ""
	run._check("選了哪一邊會存起來", is_right)
	await run._open_shop()
	var was_asked := false
	for index: int in 400:
		was_asked = was_asked or run._shop.choice.visible
		if not Story.records.is_empty():
			break
		await run._frames(1)
	is_right = not was_asked and Story.records[0].fate == DreamRecord.Fate.RETURNED
	is_right = is_right and Story.worn[2] != null and Story.worn[2].base.id == &"night_shoes"
	run._check("放下燈就是歸還，回鋪子不再問", is_right)
	await _check_faces()


## 放下燈的，說到最後一句才抬頭看你；打下去的從頭到尾都不會。
func _check_faces() -> void:
	var talk := run._shop.talk
	var wrong := ""
	for who: StringName in _kings():
		var file := "%s%s_knows" % [TalkBox.FOLDER, who]
		var has_face := ResourceLoader.exists(file + ".png") and ResourceLoader.exists(file + "_shut.png")
		if not has_face and who != LateLines.FORMER:
			wrong += "%s 沒有圖 " % who
		for fate: DreamRecord.Fate in [DreamRecord.Fate.RETURNED, DreamRecord.Fate.CLEARED]:
			var is_back := fate == DreamRecord.Fate.RETURNED
			var said := StoryLines.wakes(who, fate)
			talk.lines = said
			talk._guest = who
			talk._looks_up_at = said.size() - 1 if is_back else -1
			for index: int in said.size():
				talk.index = index
				var is_looking := talk.face_of_guest() != who
				if is_looking != (has_face and is_back and index == said.size() - 1):
					wrong += "%s 第 %d 句 " % [who, index]
			if is_back and said[-1].who != who:
				wrong += "%s 最後一句不是他說的 " % who
	run._check("放下燈的客人，最後一句會看著你", wrong == "", wrong)


func _check_strike() -> void:
	await _enter()
	_pick(TdVerdict.Side.STRIKE)
	var is_right := not king.is_alive() and Story.job.verdict == Commission.Verdict.STRUCK
	is_right = is_right and room.kills == 1 and room.exit_marker.is_open
	_tick(20.0)
	is_right = is_right and verdict.stage == TdVerdict.Stage.DONE and not room.story.is_deciding()
	is_right = is_right and room._loot.any(
		func(loot: TdLoot) -> bool: return loot.item.base.id == &"night_shoes_found"
	)
	run._check("舉起燈：王倒下，門開了，夜班鞋掉在地上", is_right)
	run._went = ""
	hero.place(room.exit_marker.ground)
	room.advance(STEP)
	await run._until(func() -> bool: return run._went == Story.SHOP)
	await run._open_shop()
	await run._until(func() -> bool: return run._shop.choice.visible)
	var choice := run._shop.choice
	var is_two := choice.count == 2 and choice._card_at(Vector2(560, 200)) < 0
	is_two = is_two and choice._card_at(Vector2(220, 200)) == 0
	is_two = is_two and choice._card_at(Vector2(420, 200)) == 1
	run._check("舉起燈之後，回鋪子只剩清除和收押", is_two and not run._shop.talk.visible)


## 散客的王照舊直接打倒，主線的每一隻都走得完兩條路。
func _check_others() -> void:
	await _enter(&"ines", false)
	_stop_king()
	var is_right := not king.is_alive() and verdict == null and room.exit_marker.is_open
	run._check("散客的王照舊直接打倒", is_right)
	for who: StringName in _kings():
		if who == &"ines":
			continue
		for side: int in 2:
			await _check_king(who, side)


## 哥哥的那一隻要先過 23:50，另外在 LateCheck 裡走。
func _kings() -> Array:
	return Commission.MAINS.keys().filter(
		func(who: StringName) -> bool: return who != &"brother")


## 每隻王都有自己的東西：停在招式中間，場上不能留下任何會傷人或擋路的。
func _check_king(who: StringName, side: int) -> void:
	await _enter(who)
	var moves := king._all_moves() + [king._rage_move()]
	var is_right := true
	king._begin(moves[(side + 1) % moves.size()])
	for index: int in 50:
		hero.tick(STEP)
		king.tick(STEP)
	_stop_king()
	is_right = king.has_stopped and king._hazards.is_empty() and verdict != null and king.visible
	_to_choice()
	is_right = is_right and room.map.fits(verdict.guest.ground, 9.0) and verdict._phone == null
	_tick(0.1)
	verdict.held[side] = true
	_tick(0.7)
	is_right = is_right and king.action in (["down"] if who == &"walt" and side == 1 else (
		["cast"] if who == &"walt" else [["cower", "bar"][side]]
	))
	_tick(0.4)
	verdict.held = [false, false]
	var said: Array[String] = []
	for index: int in 1400:
		_tick(STEP)
		if said.is_empty() or said[-1] != room.story.subtitle:
			said.append(room.story.subtitle)
		if not verdict.is_busy():
			break
	is_right = is_right and verdict.stage == TdVerdict.Stage.DONE and room.exit_marker.is_open
	is_right = is_right and king.is_alive() == (side == TdVerdict.Side.SPARE)
	var wanted := LateLines.farewell(who, side == TdVerdict.Side.SPARE)
	for line: StoryLines.Line in wanted:
		is_right = is_right and (line.who == StoryLines.NONE or line.text in said)
	is_right = is_right and wanted[-1].text == said[-1]
	is_right = is_right and hero.ground.distance_to(verdict.guest.ground) < 40.0
	var name_of: String = Commission.PLANS[who][0]
	run._check("%s 的王停下來，%s走得完" % [name_of, ["舉起燈", "放下燈"][side]], is_right, king.action)


## Paul 的王停在門裡、Theo 的王混在一群人裡，也要自己走出來、現出真的那一個。
func _check_hiding() -> void:
	await _enter(&"paul")
	var seller := king as TdBossReturns
	seller._begin(TdBoss.Move.VISIT)
	for index: int in 200:
		if seller.is_inside:
			break
		king.tick(STEP)
	var is_right := seller.is_inside
	_stop_king()
	_tick(0.2)
	is_right = is_right and not seller.is_inside and king.visible and seller.parcels.is_empty()
	is_right = is_right and room.map.fits(king.ground, king.wall_radius())
	run._check("Paul 的王停在門裡，會自己走出來", is_right)
	await _enter(&"theo")
	var many := king as TdBossStranger
	many._begin(TdBoss.Move.SPLIT)
	king.tick(STEP)
	var doubles := many.doubles.duplicate()
	is_right = many.is_mixed() and doubles.size() > 1
	_stop_king()
	var hit := HitInfo.new()
	hit.amount = 10.0
	doubles[0].receive(hit, Vector2.RIGHT)
	is_right = is_right and king.has_stopped and not many.is_mixed() and king._hazards.is_empty()
	is_right = is_right and doubles.all(func(one: TdDouble) -> bool: return not one.is_alive())
	run._check("Theo 的王混在人群裡被打到底，馬上停下來，假的都散掉", is_right)


## 每隻王的每一招，出到一半都停得下來；貼著牠打也會退開，不會三個人疊在一起。
func _check_every_move() -> void:
	for who: StringName in _kings():
		var is_right := true
		var closest := INF
		var worst := ""
		await _enter(who)
		var moves := king._all_moves() + [king._rage_move()]
		for index: int in moves.size():
			if index > 0:
				await _enter(who)
			for step: int in 60:
				hero.tick(STEP)
			king._begin(moves[index])
			for step: int in 40 + index * 15:
				king.tick(STEP)
			hero.place(king.ground)
			_stop_king()
			_to_choice()
			var gap := hero.ground.distance_to(king.ground)
			gap = minf(gap, hero.ground.distance_to(verdict.guest.ground))
			gap = minf(gap, king.ground.distance_to(verdict.guest.ground))
			closest = minf(closest, gap)
			var is_clear := king.has_stopped and king._hazards.is_empty() and king.visible
			is_clear = is_clear and room.map.fits(king.ground, king.wall_radius())
			is_clear = is_clear and hero.health == hero.max_health
			if not is_clear or gap < 36.0:
				worst += " %d" % moves[index]
			is_right = is_right and is_clear and gap >= 36.0
		run._check(
			"%s 的王每一招中間都停得下來，不會疊在一起" % Commission.PLANS[who][0],
			is_right, "最近 %.0f%s" % [closest, worst]
		)


## 燈快滅時停下來，要亮回來才看得到人；話說完之後，夢的規則不再跑。
func _check_after() -> void:
	await _enter(&"paul")
	hero.glow = 0.05
	_stop_king()
	_to_choice()
	var is_right := hero.glow > 0.95
	_tick(0.1)
	verdict.held[TdVerdict.Side.SPARE] = true
	_tick(0.9)
	is_right = is_right and hero.glow < 0.3
	_tick(20.0)
	var glow := hero.glow
	is_right = is_right and verdict.stage == TdVerdict.Stage.DONE
	for index: int in 300:
		room.advance(STEP)
	run._check("燈快滅時會亮回來，說完話也不會再變暗", is_right and hero.glow >= glow, "%.2f" % glow)
	await _enter(&"theo")
	hero.forgotten = hero.skills[0]
	_stop_king()
	_to_choice()
	_tick(0.1)
	verdict.held[TdVerdict.Side.SPARE] = true
	_tick(1.0)
	var umbrella := (king as TdBossStranger).umbrella
	var lain := umbrella.position
	_tick(20.0)
	is_right = umbrella.position.distance_to(lain) < 1.0
	for index: int in 1200:
		room.advance(STEP)
		is_right = is_right and hero.forgotten == null
	run._check("Theo 的傘落地就不動，說完話也不會再忘記技能", is_right)


## 最後一擊的同時自己也倒下：先醒來，不會在倒著的時候問。
func _check_trade() -> void:
	await _enter()
	hero.health = 0.0
	hero._enter(TdPlayer.State.DOWN)
	_stop_king()
	_tick(3.0)
	var is_right := verdict.stage == TdVerdict.Stage.STILL and verdict.guest == null
	room.advance(2.0)
	is_right = is_right and Story.just_woke and Story.phase == Story.Phase.SLEEPING
	run._check("同歸於盡就先醒來，單子還在", is_right)


## 站在哪裡都看得到人、走得到她面前，手機也看得到。
func _check_places() -> void:
	var is_right := true
	var worst := 0.0
	var lowest := 0.0
	for way: Vector2 in [Vector2(-80, -80), Vector2(-150, 60), Vector2(200, 120), Vector2(90, -90)]:
		await _enter()
		var spot := king.ground + way
		while not room.map.fits(spot, 13.0):
			spot += Vector2(8, 0)
		hero.place(spot)
		_stop_king()
		_to_choice()
		var camera := verdict.camera_spot()
		for actor: TdActor in [hero, verdict.guest, king]:
			lowest = maxf(lowest, actor.position.y - camera.y + 180.0)
			is_right = is_right and absf(actor.position.x - camera.x) < 300.0
		_tick(0.1)
		verdict.held[TdVerdict.Side.STRIKE] = true
		_tick(1.1)
		verdict.held = [false, false]
		is_right = is_right and verdict._phone.visible and verdict._phone.light > 0.5
		for index: int in 400:
			if verdict._has_met:
				break
			_tick(STEP)
		worst = maxf(worst, hero.ground.distance_to(verdict.guest.ground))
		is_right = is_right and hero.aim.dot(verdict.guest.ground - hero.ground) > 0.0
	run._check("從四面都走得到她面前", is_right and worst < 40.0, "最遠 %.0f" % worst)
	run._check("選項不會蓋住王和客人", lowest < 270.0, "最低 %.0f" % lowest)
	await _enter()
	var door := room.exit_marker.ground
	king.place(door + Vector2(-50, 0))
	hero.place(door + Vector2(-130, 0))
	_stop_king()
	_tick(1.2)
	is_right = verdict.guest.ground.distance_to(door) > TdVerdict.DOOR_GAP
	run._check("王停在門邊，她也不會站在門口", is_right)


## 招式放到一半、恐慌扣到最後一點，都一樣停下來。
func _check_casts() -> void:
	await _enter()
	hero.look = (king.ground - hero.ground).normalized()
	hero.target_point = king.ground
	for index: int in hero.skills.size():
		hero.press_skill(index)
		for step: int in 40:
			hero.tick(STEP)
	king.health = 1.5
	king.hurt_quietly(20.0)
	verdict = room.story.verdict
	verdict.set_physics_process(false)
	var is_right := king.has_stopped and king.health == 1.0
	await run._seconds(2.6)
	_tick(0.5)
	var left := room.world.get_children().filter(
		func(child: Node) -> bool: return child is TdTicket or child is TdBell or child is TdStamp
	)
	is_right = is_right and left.is_empty() and king.health == 1.0 and hero.casting == null
	run._check("被恐慌扣到最後一點也停得下來，放到一半的招都收掉", is_right)


## 全部交給引擎自己跑，用真的按鍵選。
func _check_real_keys() -> void:
	await _enter()
	for node: Node in [room, hero, king]:
		node.set_physics_process(true)
	hero.scripted = false
	_key(true)
	_hit(99999.0)
	verdict = room.story.verdict
	# 停下來之前就按著 F，說話時沒放開，不能一說完就選了。
	await run._until_seconds(func() -> bool: return verdict.stage == TdVerdict.Stage.TRUTH, 3.0)
	for index: int in 300:
		if verdict.stage == TdVerdict.Stage.CHOICE:
			break
		verdict.skip()
		await run._frames(1)
	await run._seconds(1.3)
	var is_right := verdict.stage == TdVerdict.Stage.CHOICE and verdict.picked < 0
	_key(false)
	await run._seconds(0.2)
	_key(true)
	await run._seconds(1.4)
	_key(false)
	is_right = is_right and verdict.picked == TdVerdict.Side.SPARE
	await run._until_seconds(func() -> bool: return not verdict.is_busy(), 18.0)
	is_right = is_right and room.exit_marker.is_open and not hero.scripted
	run._check("用真的按鍵按住 F，引擎自己跑到門打開", is_right)


func _key(is_down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	event.pressed = is_down
	Input.parse_input_event(event)
