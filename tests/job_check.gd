class_name JobCheck
extends RefCounted
## 委託單的檢查：階級、詞綴、碎屑改單、存檔、挑單畫面，還有每條詞綴在夢裡真的生效。
## 由 story_runner 帶著跑，借它開鋪子和夢境。

const RunnerScript := preload("res://tests/story_runner.gd")
const PATH := "user://test_jobs.json"
const RULES := Commission.RULES
## 寫死一份，資料檔被改壞才看得出來。
const FEWEST: Array[int] = [0, 0, 0, 2, 2, 2, 3, 3, 3, 4]
const MOST: Array[int] = [1, 1, 1, 3, 3, 3, 4, 4, 4, 4]

var run: RunnerScript


func _init(host: RunnerScript) -> void:
	run = host


func all() -> void:
	_check_rolls()
	_check_board()
	_check_crafts()
	_check_save()
	await _check_ticket()
	await _check_dream()
	await _check_moments()
	await _check_hud()
	_check_pay()


static func forge(tier: int, ids: Array[StringName]) -> Commission:
	var job := Commission.random_one(RandomNumberGenerator.new(), 500, 1)
	job.map_seed = 11
	job.tier = tier
	job.affixes = ids.duplicate()
	job.gift = &"again"
	return job


func _check_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wrong := ""
	var seen: Dictionary[StringName, bool] = {}
	for index: int in 2000:
		var tier := 1 + index % RULES.most_tier
		var job := Commission.random_one(rng, 500, tier)
		var ids: Dictionary[StringName, bool] = {}
		for id: StringName in job.affixes:
			ids[id] = true
			seen[id] = true
		if ids.size() != job.affixes.size():
			wrong = "重複"
		if ids.size() < FEWEST[tier - 1] or ids.size() > MOST[tier - 1]:
			wrong = "第 %d 階有 %d 條" % [tier, ids.size()]
	run._check("擲 2000 張單子：條數照階級、不重複、六條都會出", wrong == "" and seen.size() == 6, wrong)
	var low := forge(1, [])
	var high := forge(10, [])
	var is_right := low.life() == 1.0 and low.harm() == 1.0 and absf(high.life() - 14.9) < 0.05
	is_right = is_right and absf(high.harm() - 4.44) < 0.01
	run._check("第 1 階照舊，第 10 階體力 14.9 倍、傷害 4.4 倍", is_right, "傷害 %.2f 倍" % high.harm())


func _check_board() -> void:
	Story.reset()
	var is_right := true
	var tops := ""
	Story.refill_board()
	is_right = Story.board.all(func(job: Commission) -> bool: return job.tier == 1)
	for index: int in 14:
		var top := mini(Story.depth + 1, RULES.most_tier)
		var best: Commission = Story.board[0]
		for job: Commission in Story.board:
			best = job if job.tier > best.tier else best
			is_right = is_right and job.tier >= maxi(top - 2, 1) and job.tier <= top
			is_right = is_right and job.affixes.size() >= FEWEST[job.tier - 1]
		is_right = is_right and best.tier == top
		tops += "%d " % best.tier
		Story.accept(best)
		var record := Story.settle(DreamRecord.Fate.CLEARED)
		is_right = is_right and record.opened == (top + 1 if index < RULES.most_tier - 1 else 0)
		Story.refill_board()
	run._check("打完最高的就出現高一階，牆上一定有一張最高的", is_right and Story.depth == 10, tops)
	Story.reset()
	Story.depth = 5
	Story.refill_board()
	var tiers := Story.board.slice(0, 3).map(func(job: Commission) -> int: return job.tier)
	tiers.sort()
	is_right = tiers.size() == 3 and tiers[2] == 6 and tiers[1] < 6 and tiers[0] >= 4
	# 放在牆上、階級沒變的，拿掉的詞綴不會長回來。
	Story.board[0].affixes.clear()
	Story.refill_board()
	is_right = is_right and Story.board[0].affixes.is_empty()
	run._check("只有一張最高階，其他低一到兩階；拿掉的詞綴不會長回來", is_right, str(tiers))


func _check_crafts() -> void:
	Story.reset()
	var job := forge(4, [&"heavy", &"crowd"])
	var is_right := job.craft(&"fear") == "沒有恐懼碎屑"
	for kind: StringName in Gear.SHARDS:
		Story.bits[kind] = 200
	var changes: Dictionary[int, bool] = {}
	for index: int in 100:
		var before := job.affixes.duplicate()
		is_right = is_right and job.craft(&"repeat") == "" and job.affixes.size() == 2
		var kept := job.affixes.filter(func(id: StringName) -> bool: return id in before)
		is_right = is_right and kept.size() == 1 and job.affixes[0] != job.affixes[1]
		is_right = is_right and job.craft(&"desire") == "" and job.affixes.size() == 3
		is_right = is_right and job.craft(&"fear") == "" and job.affixes.size() == 3
		is_right = is_right and job.craft(&"wake") == "" and job.affixes.size() == 2
		changes[hash(job.affixes)] = true
	is_right = is_right and changes.size() > 10 and Story.shards == 400
	run._check("碎屑改單子：重洗、加一條、換掉一條、拿掉一條", is_right, "%d 種" % changes.size())
	job.craft(&"desire")
	job.craft(&"desire")
	var left := Story.shards
	is_right = job.affixes.size() == 4 and job.craft(&"desire") != ""
	var plain := forge(1, [])
	for kind: StringName in [&"fear", &"repeat", &"wake"]:
		is_right = is_right and plain.craft(kind) != ""
	run._check("改單子不能用的時候不會扣碎屑", is_right and Story.shards == left)


func _check_save() -> void:
	run._clear_saves(PATH)
	Story.save_path = PATH
	Story.reset()
	Story.depth = 4
	Story.refill_board()
	Story.board[0].affixes = [&"limit", &"heavy"]
	var before := _written()
	Story.save()
	Story.reset()
	var is_kept := Story.depth == 0 and Story.load_game() and Story.depth == 4
	var is_named: bool = Story.board[0].total(&"limit") == 300.0
	run._check("階級和詞綴都會存檔", is_kept and is_named and _written() == before, _written())
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	data["board"][0]["affixes"] = ["沒有這種", 5, "crowd", "crowd"]
	data["board"][0]["tier"] = 99
	run._put(PATH, JSON.stringify(data))
	Story.reset()
	var is_clean := Story.load_game() and Story.board[0].tier == RULES.most_tier
	is_clean = is_clean and Story.board[0].affixes == [&"crowd"] and run.plain_count() == 3
	run._check("存檔裡看不懂的委託詞綴會丟掉", is_clean, str(Story.board[0].affixes))
	# 還沒有階級的舊存檔，已經做完第一晚。
	Story.reset()
	Story.accept(Commission.main(&"ines"))
	Story.settle(DreamRecord.Fate.CLEARED)
	Story.refill_board()
	Story.save()
	data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	data.erase("depth")
	for job: Dictionary in data["board"]:
		job.erase("tier")
		job.erase("affixes")
	run._put(PATH, JSON.stringify(data))
	Story.reset()
	is_kept = Story.load_game() and Story.depth == 1 and run.plain_count() == 3
	is_kept = is_kept and Story.board[0].tier == 1 and Story.board[0].affixes.is_empty()
	Story.refill_board()
	is_kept = is_kept and run.plain_count() == 3 and Story.board[2].tier == 2
	run._check("舊存檔的單子當成第 1 階，牆上補得出第 2 階", is_kept)
	run._clear_saves(PATH)
	Story.save_path = ""


func _written() -> String:
	var words := ""
	for job: Commission in Story.board:
		words += "%d%s " % [job.tier, "、".join(PackedStringArray(job.affixes))]
	return words


## 挑單：真的按鍵換單子、改單子、接下，也用滑鼠。
func _check_ticket() -> void:
	ShopView.is_instant = true
	Story.reset()
	Story.night = 2
	Story.phase = Story.Phase.FREE
	await run._open_shop()
	await run._until(func() -> bool: return not run._shop.is_busy)
	Story.board = [
		forge(6, [&"heavy", &"limit", &"foresight"]), forge(5, [&"crowd", &"recall"]), forge(4, []),
	]
	for kind: StringName in Gear.SHARDS:
		Story.bits[kind] = 2
	ShopView.is_instant = false
	var ticket := run._shop.ticket
	run._shop.interact(&"board")
	await run._seconds(0.5)
	await _keys([KEY_D, KEY_D, KEY_D, KEY_A])
	var is_right := ticket.visible and ticket.index == 2
	# 第三張沒有詞綴：清醒不能用，慾望加一條。
	await _keys([KEY_S, KEY_D, KEY_D, KEY_D, KEY_F])
	is_right = is_right and Story.shards == 8 and ticket.act == 3
	await _keys([KEY_A, KEY_A, KEY_F])
	is_right = is_right and Story.shards == 7 and Story.board[2].affixes.size() == 1
	run._check("挑單時用按鍵換單子、用碎屑改單子", is_right, "剩 %d 個" % Story.shards)
	await _keys([KEY_ESCAPE, KEY_D])
	is_right = ticket.visible and ticket.act == -1 and ticket.index == 0
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = ticket._act_box(1).get_center()
	ticket.handle(click)
	is_right = is_right and Story.board[0].affixes.size() == 4 and Story.bits[&"desire"] == 0
	click.position = Vector2(4, 4)
	ticket.handle(click)
	is_right = is_right and ticket.visible
	await run._seconds(0.3)
	await run._shot("22_ticket")
	click.position = TicketView.BOX.get_center()
	ticket.handle(click)
	is_right = is_right and not ticket.visible and Story.job != null and Story.job.tier == 6
	run._check("滑鼠點碎屑就改，點單子才接下", is_right)
	ShopView.is_instant = true
	await run._until(func() -> bool: return not run._shop.is_busy)
	await _check_giving_up()


## 打不過的單子退得掉；同一張不會原樣再出現，不然可以重複撿。
func _check_giving_up() -> void:
	var ticket := run._shop.ticket
	var held := Story.job
	Story.money = 7
	ShopView.is_instant = false
	run._shop.interact(&"board")
	await run._seconds(0.5)
	await _keys([KEY_S, KEY_F])
	await run._shot("25_give_up")
	var is_right := ticket.visible and ticket.act == -1 and Story.job == held
	await _keys([KEY_ESCAPE])
	is_right = is_right and not ticket.visible and Story.job == held
	await run._until(func() -> bool: return not run._shop.is_busy)
	run._shop.interact(&"board")
	await run._seconds(0.5)
	await _keys([KEY_F, KEY_F])
	ShopView.is_instant = true
	await run._until(func() -> bool: return not run._shop.is_busy)
	is_right = is_right and Story.job == null and Story.phase == Story.Phase.FREE
	is_right = is_right and run.plain_count() == 3 and Story.money == 7
	is_right = is_right and not run._shop.portal.is_open() and not run._shop._chair_ticket.visible
	run._check("看委託牆可以退掉手上的單子，要按兩次", is_right)
	Story.reset()
	Story.refill_board()
	is_right = true
	for turn: int in 30:
		var last := Story.board[2]
		Story.accept(last)
		Story.give_up()
		for job: Commission in Story.board:
			is_right = is_right and job.map_seed != last.map_seed
	run._check("退掉的單子不會原樣再出現", is_right and run.plain_count() == 3)


func _keys(codes: Array[Key]) -> void:
	for code: Key in codes:
		run._press(code)
		await run._frames(2)


func _enter(job: Commission) -> TdRoom:
	Story.reset()
	Story.accept(job)
	await run._open_dream()
	return run._room


func _count(room: TdRoom) -> Dictionary[int, float]:
	var found: Dictionary[int, float] = {}
	for enemy: TdEnemy in room.enemies():
		found[enemy.kind] = enemy.max_health
	return found


func _check_dream() -> void:
	var room := await _enter(forge(1, []))
	var plain := _count(room)
	var few := room.enemies().size()
	var is_soft := room.player.harm == 1.0 and room.time_left() == INF
	room = await _enter(forge(6, [&"heavy", &"crowd", &"limit"]))
	var ratio := pow(1.35, 5) * 1.3
	var many := room.enemies().size()
	var is_right := is_soft and many > few * 1.25 and many < few * 1.55
	for enemy: TdEnemy in room.enemies():
		is_right = is_right and is_equal_approx(enemy.max_health, plain[enemy.kind] * ratio)
		is_right = is_right and enemy.health == enemy.max_health
	run._check("階級和「睡得很沉」加體力，「人很多」多四成", is_right, "%d→%d 隻" % [few, many])
	room.advance(0.01)
	var hit := HitInfo.new()
	hit.amount = 10.0
	room.player.receive(hit, Vector2.LEFT)
	is_right = is_equal_approx(room.player.max_health - room.player.health, 10.0 * pow(1.18, 5))
	room.story.spent = 299.0
	room.advance(0.01)
	var before := room.player.harm
	await run._frames(3)
	Story.set_crisp(false)
	await run._seconds(0.3)
	await run._shot("23_job_hud")
	room.story.spent = 301.0
	room.advance(0.01)
	is_right = is_right and is_equal_approx(room.player.harm, before * 1.5)
	run._check("敵人的傷害跟著階級，超過 5 分鐘再多五成", is_right, "%.2f 倍" % before)
	room.story.spent = 0.0
	room.elapsed = 40.0
	room.finished = true
	await room.story.pass_door()
	is_right = is_equal_approx(room.story.spent, 40.0) and room.time_left() < 260.5
	is_right = is_right and is_equal_approx(room.boss.max_health, 5000.0 * ratio)
	run._check("王也變強，限時從地圖接著算", is_right, "%.0f" % room.boss.max_health)
	room = await _enter(forge(1, [&"foresight", &"recall"]))
	room.finished = true
	await room.story.pass_door()
	var blow := HitInfo.new()
	blow.amount = 99999.0
	is_right = not room.boss.receive(blow, Vector2.LEFT) and room.boss.is_alive()
	room.boss.receive(blow, Vector2.LEFT)
	await run._frames(3)
	is_right = is_right and not room.boss.is_alive() and _recalls(room).is_empty()
	run._check("王也閃得掉第一下，倒下後不重播", is_right)


func _check_moments() -> void:
	var room := await _enter(forge(5, [&"foresight", &"recall", &"restless", &"crowd"]))
	var player := room.player
	var foe: TdEnemy = room.enemies().filter(
		func(enemy: TdEnemy) -> bool: return enemy.kind == TdEnemy.Kind.SHADE
	)[0]
	player.place(foe.ground + Vector2(30, 0))
	var hit := HitInfo.new()
	# 裝備的震開不會痛，不算第一下。
	foe.receive(hit, Vector2.LEFT)
	hit.amount = 99999.0
	var is_right := not foe.receive(hit, Vector2.LEFT) and foe.health == foe.max_health
	is_right = is_right and foe.state == TdEnemy.State.APPROACH
	foe.receive(hit, Vector2.LEFT)
	run._check("「早就知道」只閃得掉第一下", is_right and not foe.is_alive())
	await run._frames(2)
	var recalls := _recalls(room)
	is_right = recalls.size() == 1 and recalls[0].covers(player.ground, player.radius)
	Story.set_crisp(false)
	await run._seconds(0.4)
	await run._shot("24_recall")
	player.health = player.max_health
	player._invulnerable_left = 0.0
	if is_right:
		recalls[0].finish()
	is_right = is_right and player.health < player.max_health
	run._check("「記得特別清楚」倒下後再打一次", is_right, "剩 %d" % roundi(player.health))
	var lover: TdEnemy = room.enemies().filter(
		func(enemy: TdEnemy) -> bool: return enemy.is_alive() and not enemy.is_guard
	)[0]
	lover.has_foresight = false
	lover.add_charm(9999.0)
	var was_charmed := lover.is_charmed()
	var many := _recalls(room).size()
	lover.receive(hit, Vector2.LEFT)
	await run._frames(2)
	is_right = was_charmed and not lover.is_alive() and _recalls(room).size() <= many
	run._check("倒戈的敵人倒下，不會重播攻擊打我", is_right)
	await _check_walls(room)
	player.place(TdMap.cell_center(room.map.start_cell))
	player.health = 50.0
	var before := room.shards
	for index: int in 5:
		var marker := room._add_marker(player.ground, false)
		room.advance(0.001)
		is_right = is_right and marker not in room.markers
	is_right = is_right and player.health <= 50.0 and room.shards - before == 7
	run._check("「反覆驚醒」不恢復睡意，碎屑多五成", is_right, "%d 個" % (room.shards - before))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var counts: Array[int] = [0, 0]
	for index: int in 6000:
		counts[0] += Gear.drops(rng, 5, false, false).size()
		counts[1] += Gear.drops(rng, 5, false, false, 0.65).size()
	var ratio := counts[1] / float(counts[0])
	is_right = absf(ratio - 1.65) < 0.2 and Gear.drops(rng, 10, false, true)[0].level == 4
	run._check("掉寶增加真的多掉，階級高掉得好", is_right, "%.2f 倍" % ratio)


func _recalls(room: TdRoom) -> Array[TdRecall]:
	var found: Array[TdRecall] = []
	for child: Node in room.world.get_children():
		if child is TdRecall and not child.is_queued_for_deletion():
			found.append(child as TdRecall)
	return found


## 每一種敵人都重播得出來，隔著牆不會打到。
func _check_walls(room: TdRoom) -> void:
	var player := room.player
	var shapes: Dictionary[int, bool] = {}
	var is_right := true
	for enemy: TdEnemy in room.enemies():
		if not enemy.is_alive():
			continue
		player.place(enemy.ground + Vector2(12, 0))
		var recall := TdRecall.create(enemy, player)
		shapes[recall.shape] = true
		is_right = is_right and recall.covers(player.ground, player.radius)
		recall.free()
	var recall := TdRecall.create(room.guard, player)
	# 隨便找一個看不到的地方。
	for y: int in room.map.size.y:
		for x: int in room.map.size.x:
			var at := TdMap.cell_center(Vector2i(x, y))
			if room.map.fits(at, 9.0) and not room.map.has_sight(recall.ground, at):
				player.place(at)
	player.health = player.max_health
	player._invulnerable_left = 0.0
	recall.strike(player)
	is_right = is_right and player.health == player.max_health
	recall.free()
	run._check("四種敵人都重播得出來，隔牆打不到", is_right and shapes.size() >= 2, str(shapes.size()))


func _check_pay() -> void:
	Story.reset()
	var choice := ChoiceView.new()
	Story.accept(forge(3, [&"limit"]))
	choice.job = Story.job
	var is_told := choice.texts(0)[1].begins_with("109 元")
	Story.settle(DreamRecord.Fate.CLEARED)
	# 第 3 階多三成，和詞綴的加成相乘。第 1 階不變。
	var is_right := forge(1, []).pay() == 60 and forge(10, []).pay() == 141
	is_right = is_right and Story.money == 109 and Story.last_record.earned == 109
	Story.accept(forge(3, [&"foresight", &"recall"]))
	choice.job = Story.job
	is_told = is_told and choice.texts(2)[1] .begins_with("20 個碎屑")
	choice.free()
	Story.settle(DreamRecord.Fate.RETURNED)
	is_right = is_right and Story.shards == 20 and Story.last_record.earned == 20
	run._check("錢和歸還的碎屑照詞綴增加，三選一寫的一樣", is_right and is_told, "%d 元 %d 個" % [Story.money, Story.shards])


## 夢裡的介面：詞綴最多、觸發最多，每張地圖、每隻王輪一遍，都不能疊在一起或跑出畫面。
func _check_hud() -> void:
	var most: Array[StringName] = [&"limit", &"heavy", &"recall", &"foresight"]
	var room := await _enter(forge(20, most))
	var hud := room.hud
	var player := room.player
	player.has_shoes = true
	for index: int in 4:
		var made := Trigger.new()
		made.support = Links.find(&"on_crit")
		made.skill = Skill.create(player.skills[0].data, player)
		player.triggers.append(made)
	var wrong := ""
	for count: int in 5:
		room.job.affixes = most.slice(0, count)
		wrong += _overlaps(hud, "跑圖 %d 條" % count)
	room.build_arena(1)
	var king := room.boss as TdBoss
	var own := room.theme
	for place: StringName in Commission.PLACES:
		room.theme = load("res://data/dreams/%s/theme.tres" % place) as DreamTheme
		king.data = room.theme.boss
		for count: int in 2:
			room.job.affixes = most.slice(0, count)
			wrong += _overlaps(hud, "%s %d 條" % [place, count])
	room.theme = own
	king.data = own.boss
	run._check("夢裡的介面最擠的時候也不會疊在一起", wrong == "", wrong)
	# 打王時小地圖收起來，王倒下才回來。
	await run._frames(2)
	var is_right := not hud.minimap.visible
	king.health = 0.0
	king._enter(TdEnemy.State.DEAD)
	await run._frames(2)
	run._check("打王時收起小地圖，王倒下就回來", is_right and hud.minimap.visible)
	player.triggers.clear()
	# 票根上的字不能碰到紅章。
	var wide := 0.0
	for place: StringName in Commission.PLACES:
		wide = maxf(wide, HudArt.width_of(Commission.PLACES[place], 11))
	var rng := RandomNumberGenerator.new()
	for index: int in 200:
		wide = maxf(wide, HudArt.width_of(Commission.random_one(rng, index, 1).client + "的夢", 13))
	run._check("票根上的字不會碰到紅章", wide <= 104.0, "最寬 %.0f" % wide)
	var owned: Array[Array] = [[&"coin", 99999], [&"shard", 9999], [&"talent", 12]]
	wide = ShopOverlay.owned_gap(owned) * 2.0
	for thing: Array in owned:
		wide += HudArt.width_of(str(thing[1])) + 15.0
	run._check("錢很多的時候也寫得進鋪子的票根", wide <= 131.0, "%.0f" % wide)


func _overlaps(hud: TdHud, where: String) -> String:
	var boxes := hud.boxes()
	var names := boxes.keys()
	var wrong := ""
	for index: int in names.size():
		var box := boxes[names[index]]
		if not Rect2(0, 0, 640, 360).encloses(box):
			wrong += "%s：%s 跑出畫面 %s　" % [where, names[index], box]
		for other: int in range(index + 1, names.size()):
			if box.intersects(boxes[names[other]]):
				wrong += "%s：%s 碰到 %s　" % [where, names[index], names[other]]
	return wrong
