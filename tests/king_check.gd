class_name KingCheck
extends RefCounted
## Theo 的王「認不得的人」和 Grace 的王「念名單的人」。由 topdown_runner 帶著跑，借它的房間。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const BossBot := preload("res://scripts/topdown/td_bot.gd")
const Kit := preload("res://tests/kit.gd")
const STEP := 1.0 / 60.0

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer
var king: TdBoss


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room
	hero = host._player


func all() -> void:
	room.dream_index = RunnerScript.DREAMS.find("notes")
	var theo: Dictionary[TdBoss.Move, String] = {
		TdBoss.Move.NOTES: "便條", TdBoss.Move.UMBRELLA: "借傘",
		TdBoss.Move.SWEEP: "張傘橫掃", TdBoss.Move.SPLIT: "認錯人",
	}
	_check_moves("Theo", theo)
	_check_found()
	_check_wrong()
	_check_shadow()
	_check_corner()
	_check_cut()
	_check_clues()
	_check_skills()
	await _check_engine()
	_check_dodge("Theo", theo)
	run._test_boss_fight("機器人打得倒認不得的人", 120.0)
	room.dream_index = RunnerScript.DREAMS.find("office")
	var grace: Dictionary[TdBoss.Move, String] = {
		TdBoss.Move.READ: "念號碼", TdBoss.Move.WHIP: "名單鞭",
		TdBoss.Move.STARE: "所有人轉頭", TdBoss.Move.PAIR: "兩個名字一起念",
	}
	_check_moves("Grace", grace)
	_check_pads()
	_check_stare()
	_check_whip()
	_check_dodge("Grace", grace)
	run._test_boss_fight("機器人打得倒念名單的人", 120.0)
	room.dream_index = 0
	run._reset()


func _enter(map_seed := 5) -> void:
	king = run._enter_arena(map_seed)
	king._enter(TdEnemy.State.APPROACH)
	hero.place(king.ground + Vector2(50, 40))


func _tick(seconds := STEP) -> void:
	for index: int in roundi(seconds / STEP):
		king.tick(STEP)
		run._advance_hazards()


## 站著不動讓牠打：每招都會出、都打得到，不會走出場地。
func _check_moves(
	who: String, moves: Dictionary[TdBoss.Move, String], beside: Array[TdBoss.Move] = []
) -> void:
	_enter()
	king._rng.seed = 4
	var used: Dictionary[int, int] = {}
	var hurts: Dictionary[int, int] = {}
	king.move_changed.connect(func(next: TdBoss.Move) -> void: used[next] = used.get(next, 0) + 1)
	var is_inside := true
	for index: int in 60 * 100:
		if index == 60 * 50:
			king.health = king.max_health * 0.5
			king.hurt_quietly(1.0)
		var before := hero.health
		hero.tick(STEP)
		_tick()
		if hero.health < before:
			hurts[king.move] = hurts.get(king.move, 0) + 1
		hero.heal(100.0)
		Feel.reset()
		is_inside = is_inside and room.map.fits(king.ground, 9.0)
		if index % 600 == 0:
			room.effects.clear()
	var is_right := true
	for option: TdBoss.Move in moves:
		is_right = is_right and used.get(option, 0) >= 2
		is_right = is_right and (option in beside or hurts.get(option, 0) >= 1)
	run._check("%s 的王：4 招都會用，也都會中" % who, is_right, "用了 %s，打中 %s" % [used, hurts])
	run._check("%s 的王：不會走出場地" % who, is_inside)


func _check_dodge(who: String, moves: Dictionary[TdBoss.Move, String]) -> void:
	for option: TdBoss.Move in moves:
		var hurts := 0
		var rounds := 0
		for turn: int in 3:
			_enter(turn + 1)
			king._rng.seed = int(option) * 10 + turn
			king.is_enraged = true
			var bot := BossBot.new(room)
			bot.is_pacifist = true
			for index: int in 60 * 40:
				king._weak_clock = 0.0
				if king.move == TdBoss.Move.STALK and king.move_time > 0.8:
					king._begin(option)
					rounds += 1
				var before := hero.health
				bot.think()
				run._play(STEP)
				king.tick(STEP)
				hurts += 1 if hero.health < before else 0
				hero.heal(100.0)
				Feel.reset()
				if index % 600 == 0:
					room.effects.clear()
		run._check(
			"%s 的王半血後的「%s」躲得掉" % [who, moves[option]],
			hurts <= rounds / 5, "%d 輪中 %d 下" % [rounds, hurts]
		)


# ---- 認不得的人 ----


func _split(is_enraged := false) -> TdBossStranger:
	_enter()
	king.is_enraged = is_enraged
	king._begin(TdBoss.Move.SPLIT)
	return king as TdBossStranger


func _poke(foe: TdEnemy) -> bool:
	var hit := HitInfo.new()
	hit.amount = 20.0
	return foe.receive(hit, Vector2.RIGHT)


## 打中真的：其他人散掉，牠愣住，那是破綻。
func _check_found() -> void:
	var is_right := true
	for turn: int in 6:
		var stranger := _split()
		_tick(0.4 + turn * 0.6)
		is_right = is_right and stranger.is_mixed() and stranger.doubles.size() == 2
		_poke(stranger)
		is_right = is_right and stranger.move == TdBoss.Move.TRIP and stranger._hazards.is_empty()
		_tick(0.7)
		is_right = is_right and stranger.is_weak() and stranger.doubles.is_empty()
	run._check("認出真的，牠會愣住", is_right)


## 打到假的：不算打中，原地留下一張會爆開的便條；真的還混在裡面。
func _check_wrong() -> void:
	var stranger := _split()
	_tick(0.4)
	var double := stranger.doubles[0]
	var health := stranger.health
	var landed := _poke(double)
	var is_right := not landed and not double.is_alive() and stranger.health == health
	is_right = is_right and stranger.is_mixed() and stranger._hazards.size() == 1
	is_right = is_right and stranger._hazards[0].ground == double.ground
	# 鈴一次打到所有人，也算認出來。沒有人出手的話，牠們最後會一起衝過來。
	var lanes := 0
	for index: int in 300:
		_tick()
		lanes = maxi(lanes, stranger._hazards.size())
	is_right = is_right and lanes == 2 and not stranger.is_mixed() and stranger.doubles.is_empty()
	run._check("打到假的會散成便條，剩下的照樣衝過來", is_right, "%d 條紅線" % lanes)


## 半血前看傘，半血後看影子。關掉聲音也認得出來。
func _check_shadow() -> void:
	var stranger := _split()
	_tick(0.4)
	var is_right := stranger.umbrella.visible and stranger.doubles[0].has_shadow
	stranger = _split(true)
	_tick(0.4)
	is_right = is_right and not stranger.umbrella.visible and stranger.doubles.size() == 3
	for double: TdDouble in stranger.doubles:
		is_right = is_right and not double.has_shadow
	run._check("半血前認傘，半血後認影子", is_right)


## 不管主角站在場地哪裡，分身都不會卡在牆裡。
func _check_corner() -> void:
	_enter()
	var stranger := king as TdBossStranger
	var is_right := true
	var tried := 0
	var full := 0
	for y: int in room.map.size.y:
		for x: int in room.map.size.x:
			var at := TdMap.cell_center(Vector2i(x, y))
			if (x + y) % 3 != 0 or not room.map.fits(at, 9.0):
				continue
			tried += 1
			hero.place(at)
			stranger._begin(TdBoss.Move.SPLIT)
			is_right = is_right and room.map.fits(stranger.ground, 13.0)
			full += 1 if stranger._slots.size() == 3 else 0
			for double: TdDouble in stranger.doubles:
				if double.is_alive():
					is_right = is_right and room.map.fits(double.ground, 13.0)
			stranger._begin(TdBoss.Move.STALK)
			for index: int in 42:
				stranger.tick(STEP)
	run._check(
		"站在哪裡都圍得成一圈，不會卡在牆裡", is_right and tried > 40 and full >= tried - 3,
		"%d 格裡 %d 格圍滿" % [tried, full]
	)


## 混在人群裡時恍神或倒下，假的都要一起收掉。
func _check_cut() -> void:
	var is_right := true
	for is_kill: bool in [false, true]:
		var stranger := _split()
		_tick(0.4)
		if is_kill:
			stranger.receive(run._big_hit(), Vector2.RIGHT)
			is_right = is_right and stranger.state == TdEnemy.State.DEAD
			is_right = is_right and room.exit_marker.is_open
		else:
			stranger.add_charm(100.0)
			is_right = is_right and stranger.state == TdEnemy.State.SWOON
		_tick(0.8)
		is_right = is_right and stranger.doubles.is_empty() and stranger._hazards.is_empty()
	run._check("分身時恍神或倒下，假的都會消失", is_right)


## 除了傘和影子，沒有別的地方看得出誰是真的。
func _check_clues() -> void:
	var stranger := _split()
	var popped := [0]
	stranger.panic_hurt.connect(func(_amount: float) -> void: popped[0] += 1)
	stranger.health = stranger.max_health * 0.5 + 1.0
	stranger.add_panic(8, 40.0)
	_tick(1.6)
	var is_right: bool = stranger.is_mixed() and popped[0] == 0 and not stranger.is_enraged
	is_right = is_right and stranger.health < stranger.max_health * 0.5
	is_right = is_right and stranger.camera_spot() == TdMap.to_screen(stranger._center)
	for effect: StringName in [&"dread", &"blush"]:
		var mine: Variant = (stranger.figure.material as ShaderMaterial).get_shader_parameter(effect)
		for double: TdDouble in stranger.doubles:
			var other := double.figure.material as ShaderMaterial
			is_right = is_right and other.get_shader_parameter(effect) == mine
	_tick(6.0)
	is_right = is_right and popped[0] > 0 and stranger.is_enraged
	run._check("數字、顏色、鏡頭都不會說出誰是真的", is_right, "散開後跳了 %d 次" % popped[0])


## 沒有出手就不算打到；打散的人，紅線也跟著消失；技能不會自己認出真的。
func _check_skills() -> void:
	var stranger := _split()
	_tick(0.4)
	stranger.doubles[0].receive(HitInfo.new(), Vector2.RIGHT)
	var is_right := stranger.doubles[0].is_alive()
	while stranger._hazards.is_empty():
		_tick()
	var before := stranger._hazards.size()
	_poke(stranger.doubles[0])
	# 少一條紅線，多一張便條。
	var lanes := stranger._hazards.filter(
		func(hazard: TdHazard) -> bool: return hazard.shape == TdHazard.Shape.LANE
	)
	is_right = is_right and before == 3 and lanes.size() == 2 and stranger._hazards.size() == 3
	is_right = is_right and hero.living_enemies().has(stranger.doubles[1])
	_enter()
	var ticket := TdTicket.new()
	ticket.target = king
	ticket.fuse_left = 2.0
	ticket.skill = Kit._make(hero, ["ticket"], false)[0] as SkillTicket
	room.world.add_child(ticket)
	king._begin(TdBoss.Move.SPLIT)
	is_right = is_right and ticket.is_queued_for_deletion()
	var found := 0
	for turn: int in 8:
		stranger = _split()
		stranger._rng.seed = turn
		_tick(0.5)
		hero.place(stranger._center)
		var chase: Skill = null
		for skill: Skill in hero.skills:
			if skill is SkillChase:
				chase = skill
		chase.cooldown_left = 0.0
		hero.look = (stranger.doubles[0].ground - hero.ground).normalized()
		hero.target_point = stranger.doubles[0].ground
		hero.press_skill(hero.skills.find(chase))
		for index: int in 50:
			hero.tick(STEP)
			Feel.reset()
		found += 0 if stranger.is_mixed() else 1
	run._check("技能不會自己找出真的", is_right and found == 0, "追擊 8 次，認出 %d 次" % found)


## 前面都是手動推進的。這裡讓引擎自己跑，節點什麼時候更新、什麼時候消失才會和玩的時候一樣。
func _check_engine() -> void:
	_enter()
	var stranger := king as TdBossStranger
	var more := stranger._more
	var kept := more.doubles_time
	more.doubles_time = 0.5
	stranger.set_physics_process(true)
	var rounds := 0
	var is_right := true
	for index: int in 60 * 9:
		stranger._weak_clock = 99.0 if stranger.move == TdBoss.Move.STALK else 0.0
		var was_split := stranger.move == TdBoss.Move.SPLIT
		if index == 40 and not stranger.doubles.is_empty():
			_poke(stranger.doubles[0])
		await run.get_tree().physics_frame
		hero.heal(100.0)
		if stranger.move == TdBoss.Move.SPLIT and not was_split:
			rounds += 1
			is_right = is_right and stranger._slots.size() == 3
		is_right = is_right and stranger.move_time < 5.0
		for double: Variant in stranger.doubles:
			is_right = is_right and is_instance_valid(double)
			is_right = is_right and not (double as TdDouble).is_physics_processing()
	more.doubles_time = kept
	stranger.set_physics_process(false)
	run._check("讓引擎自己跑，一次又一次分身都正常", is_right and rounds >= 2, "%d 次" % rounds)


# ---- 念名單的人 ----


## 桌子擋得住視線，也擋得住鞭子。
func _check_whip() -> void:
	_enter()
	var roster := king as TdBossRoster
	var stopped := 0
	for turn: int in 64:
		var way := Vector2.from_angle(TAU * turn / 64.0)
		var far := roster._ray(king.ground, way.angle(), roster._more.whip_reach)
		for gap: int in range(0, int(far), 4):
			var kind := room.map.type_at(TdMap.cell_of(king.ground + way * gap))
			if kind == DreamLayout.LOW or kind == DreamLayout.BUILDING:
				stopped = -99
		stopped += 1 if far < roster._more.whip_reach else 0
	run._check("名單鞭打不穿桌子", stopped > 0, "%d 個方向被擋住" % stopped)


## 號碼照順序砸下來；兩個名字一起念時，一次砸兩個。
func _check_pads() -> void:
	var is_right := true
	for is_pair: bool in [false, true]:
		_enter()
		king._begin(TdBoss.Move.PAIR if is_pair else TdBoss.Move.READ)
		_tick()
		var pads := king._hazards.duplicate()
		# 桌子上不放號碼，所以可能少一兩個。
		is_right = is_right and pads.size() >= 5
		var by_number: Dictionary[int, Array] = {}
		for pad: TdHazard in pads:
			var number := int((pad.get_child(0) as Label).text)
			by_number[number] = by_number.get(number, []) + [pad.windup]
		is_right = is_right and by_number.size() == (ceili(pads.size() / 2.0) if is_pair else pads.size())
		for number: int in range(2, by_number.size() + 1):
			is_right = is_right and by_number[number][0] - by_number[number - 1][0] > 0.35
	run._check("號碼照順序砸，半血後兩個一起念", is_right)


## 每次叫所有人轉頭，附近都有桌子可以躲；躲在桌子後面就沒事。
func _check_stare() -> void:
	var tried := 0
	var is_right := true
	for map_seed: int in range(1, 9):
		_enter(map_seed)
		var roster := king as TdBossRoster
		# 場地會翻面，同一個位置不一定躲得到，換一邊站。
		for way: Vector2 in [Vector2(-50, 40), Vector2(50, -40), Vector2(-50, -40)]:
			if not roster._has_cover(hero.ground):
				hero.place(king.ground + way)
		if not roster._has_cover(hero.ground):
			continue
		tried += 1
		king._begin(TdBoss.Move.STARE)
		_tick()
		var gaze := king._hazards[0]
		var hidden := Vector2.INF
		for y: int in room.map.size.y:
			for x: int in room.map.size.x:
				var at := TdMap.cell_center(Vector2i(x, y))
				var is_near := at.distance_to(king.ground) < gaze.reach - 40.0
				if is_near and room.map.fits(at, 9.0) and not gaze.covers(at, 9.0):
					if at.distance_to(hero.ground) < hidden.distance_to(hero.ground):
						hidden = at
		var health := hero.health
		var is_seen := gaze.covers(hero.ground, 9.0)
		is_right = is_right and is_seen and hidden != Vector2.INF
		hero.place(hidden)
		_tick(gaze.windup + 0.1)
		is_right = is_right and hero.health == health
	run._check("所有人轉頭時，躲在桌子後面就沒事", is_right and tried >= 6, "%d 張地圖" % tried)
