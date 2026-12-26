class_name GearCheck
extends RefCounted
## 裝備的檢查：擲詞綴、碎屑、存檔、木箱畫面、掉落，還有每條詞綴在夢裡真的生效。
## 由 story_runner 帶著跑，借它開鋪子和夢境。

const RunnerScript := preload("res://tests/story_runner.gd")
const PATH := "user://test_gear.json"

var run: RunnerScript


func _init(host: RunnerScript) -> void:
	run = host


func all() -> void:
	_check_rolls()
	_check_crafts()
	_check_save()
	await _check_chest()
	await _check_loot()
	await _check_trip()
	await _check_effects()


## 做一件指定詞綴的東西，都是最高階的最高值。
static func forge(base: StringName, ids: Array[StringName], tier: int = 5) -> GearItem:
	var item := GearItem.create(Gear.find_base(base), 5)
	for id: StringName in ids:
		var affix := GearItem.Affix.new()
		affix.data = Gear.find_affix(id)
		affix.tier = tier
		affix.roll = 1.0
		item.affixes.append(affix)
	return item


static func _wrong(item: GearItem) -> String:
	var ids: Dictionary[StringName, bool] = {}
	var sides := {true: 0, false: 0}
	var specials := 0
	for affix: GearItem.Affix in item.affixes:
		var data := affix.data
		ids[data.id] = true
		sides[data.is_prefix] += 1
		specials += int(data.is_special)
		var low: float = data.lows[affix.tier - 1] - 0.001
		var top: float = data.tops[affix.tier - 1] + 0.001
		if affix.tier > item.level or item.base.place not in data.places:
			return "%s 出錯階或出錯部位" % data.id
		if affix.value() <= 0.0 or affix.value() < low or affix.value() > top:
			return "%s 超出範圍" % data.id
	if ids.size() < item.affixes.size():
		return "重複"
	return "太多" if sides[true] > 2 or sides[false] > 2 or specials > 1 else ""


func _check_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wrong := ""
	var seen: Dictionary[StringName, bool] = {}
	var rarities: Array[int] = [0, 0, 0, 0]
	for index: int in 6000:
		var item := Gear.roll(rng, 1 + index % 5, index % 7 % 5)
		wrong = _wrong(item) if wrong == "" else wrong
		if item.affixes.size() != index % 7 % 5:
			wrong = "少擲了一條"
		rarities[item.rarity()] += 1
		for affix: GearItem.Affix in item.affixes:
			seen[affix.data.id] = true
	run._check("擲 6000 件：階級、部位、前後綴、特殊條數都沒超過", wrong == "", wrong)
	var is_all := seen.size() == Gear.RULES.affixes.size() and rarities[3] == 0
	run._check("每一種詞綴都擲得出來，傳奇不會亂掉", is_all, "%d 種" % seen.size())
	var counts: Array[int] = [0, 0, 0, 0]
	for index: int in 4000:
		for item: GearItem in Gear.drops(rng, 1, false, false):
			counts[item.rarity()] += 1
	var share := (counts[0] + counts[1]) / 4000.0
	var is_right := counts[2] == 0 and absf(share - Gear.RULES.enemy_chance) < 0.02
	var king := Gear.drops(rng, 1, false, true)
	var guard := Gear.drops(rng, 1, true, false)
	is_right = is_right and king[0].rarity() == GearItem.Rarity.RARE and king.size() == 2
	is_right = is_right and guard.size() == 1 and guard[0].rarity() > 0 and king[0].level == 2
	is_right = is_right and Gear.RULES.tier_cap(5) == 3 and Gear.RULES.tier_cap(30) == 5
	run._check("一般敵人掉普通和特別，守門的和王一定掉好的", is_right, "%.3f" % share)


func _check_crafts() -> void:
	Story.reset()
	var item := forge(&"ring", [&"damage", &"crit_rate"], 2)
	item.level = 2
	Story.bag = [item]
	var is_right := Gear.craft(&"fear", item) == "沒有恐懼碎屑"
	for kind: StringName in Gear.SHARDS:
		Story.bits[kind] = 200
	var wrong := ""
	for index: int in 100:
		var before := item.affixes.size()
		is_right = is_right and Gear.craft(&"fear", item) == "" and item.affixes.size() == before
		is_right = is_right and Gear.craft(&"desire", item) == "" and item.affixes.size() == 3
		var ids := item.affixes.map(func(affix: GearItem.Affix) -> StringName: return affix.data.id)
		Gear.craft(&"repeat", item)
		is_right = is_right and ids == item.affixes.map(
			func(affix: GearItem.Affix) -> StringName: return affix.data.id
		)
		is_right = is_right and Gear.craft(&"wake", item) == "" and item.affixes.size() == 2
		wrong = _wrong(item) if wrong == "" else wrong
	is_right = is_right and Story.bits[&"fear"] == 100 and Story.bits[&"wake"] == 100
	run._check("四種碎屑：重洗、加一條、重刷數字、拿掉一條", is_right and wrong == "", wrong)
	Gear.craft(&"desire", item)
	Gear.craft(&"desire", item)
	var left: int = Story.bits[&"desire"]
	is_right = Gear.craft(&"desire", item) != "" and Story.bits[&"desire"] == left
	var plain := forge(&"pin", [])
	is_right = is_right and Gear.craft(&"fear", plain) != "" and Gear.craft(&"wake", plain) != ""
	is_right = is_right and Gear.craft(&"desire", forge(&"night_shoes", [])) != ""
	run._check("不能用的時候不會扣碎屑，傳奇不能改", is_right)


func _check_save() -> void:
	run._clear_saves(PATH)
	Story.save_path = PATH
	Story.reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for index: int in 24:
		Story.bag.append(Gear.roll(rng, 5, 4))
	Story.worn[4] = Gear.roll(rng, 5, 0)
	while Story.worn[4].base.place != &"pocket":
		Story.worn[4] = Gear.roll(rng, 5, 3)
	Gear.give_legend(&"night_shoes", true)
	Story.bits = {&"fear": 3, &"wake": 2}
	var before := _written()
	Story.save()
	Story.reset()
	var is_kept := Story.shards == 0 and Gear.is_bare() and Story.load_game()
	is_kept = is_kept and _written() == before and Story.shards == 5 and Story.worn[0] == null
	run._check("裝備、每條詞綴的數字和碎屑都會存檔", is_kept)
	# 有裝備之前的存檔：碎屑只有一個總數，夜班鞋是另外記的。
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for key: String in ["bits", "bag", "worn"]:
		data.erase(key)
	data["shards"] = 7
	data["has_shoes"] = true
	run._put(PATH, JSON.stringify(data))
	Story.reset()
	is_kept = Story.load_game() and Story.shards == 7 and Story.bits[&"fear"] == 2
	is_kept = is_kept and Story.worn[2].base.id == &"night_shoes" and Story.bag.is_empty()
	run._check("舊存檔：碎屑分成四種，夜班鞋直接穿上", is_kept)
	data["bits"] = {}
	data["bag"] = [{"base": "沒有這種"}, 5, {"base": "ring", "level": 2, "affixes": [["x", 1, 0], 3]}]
	data["worn"] = [{"base": "ring", "level": 1, "affixes": []}, {}]
	run._put(PATH, JSON.stringify(data))
	Story.reset()
	is_kept = Story.load_game() and Story.bag.size() == 1 and Gear.is_bare()
	run._check("存檔裡看不懂的裝備只丟掉那一件", is_kept and Story.worn.size() == 6)
	run._clear_saves(PATH)
	Story.save_path = ""


func _written() -> String:
	var words := ""
	for item: GearItem in Story.bag + Story.worn:
		words += "空|" if item == null else "%s|" % "、".join(GearView.words_of(item))
	return words


## 木箱：真的按鍵去裝、洗、拆，也用滑鼠和搖桿。
func _check_chest() -> void:
	Story.reset()
	Story.night = 2
	Story.phase = Story.Phase.FREE
	await run._open_shop()
	await run._until(func() -> bool: return not run._shop.is_busy)
	run._shop.interact(&"chest")
	var is_right := not run._shop.chest.visible
	run._shop.talk.close(0)
	await run._until(func() -> bool: return not run._shop.is_busy)
	Story.bag = [
		forge(&"wick", [&"weapon", &"blast", &"crit_rate", &"speed"]),
		forge(&"lace", [&"move", &"dodge"], 3), forge(&"ring", [&"brave", &"free", &"crit_damage"], 4),
		forge(&"stub", [&"damage"], 2), forge(&"tooth", [&"fear_damage", &"fear"], 4),
		forge(&"pin", []), forge(&"night_shoes", []), forge(&"stub", [&"cooldown", &"sleep"], 5),
	]
	for kind: StringName in Gear.SHARDS:
		Story.bits[kind] = 3
	var chest := run._shop.chest
	run._shop.interact(&"chest")
	await run._seconds(0.5)
	is_right = is_right and chest.visible
	await _keys([KEY_F, KEY_F])
	is_right = is_right and Story.worn[0].base.id == &"wick" and Story.bag.size() == 7
	# 裝上之後游標還在原位，下一件是鞋帶。
	await _keys([KEY_F, KEY_F])
	is_right = is_right and Story.worn[2].base.id == &"lace"
	run._check("空的木箱只說一句話，有東西就能用按鍵裝上", is_right)
	for index: int in 3:
		await _keys([KEY_F, KEY_F])
	is_right = Story.worn[3] != null and Story.worn[4] != null and Story.worn[5] != null
	is_right = is_right and Gear.wear(2) != "" and Story.bag.size() == 3
	run._check("三格口袋滿了就要先拿下一個", is_right, "箱子剩 %d 件" % Story.bag.size())
	# 夜班鞋換掉鞋帶，鞋帶回到箱子，主角馬上換樣子。
	var plain := run._shop.hero.sheet
	await _keys([KEY_D, KEY_F, KEY_F])
	await run._physics(2)
	is_right = Story.worn[2].base.is_legend and Story.bag[1].base.id == &"lace"
	is_right = is_right and plain == Gear.HERO and run._shop.hero.sheet != plain
	run._check("換上傳奇，原本那件回到箱子，主角換樣子", is_right)
	# 箱子第三件是票根：慾望加一條，再拆掉。
	await _keys([KEY_D, KEY_F, KEY_D, KEY_D, KEY_F])
	is_right = Story.bits[&"desire"] == 2 and Story.bag[2].affixes.size() == 3
	await run._seconds(0.4)
	await run._shot("20_chest")
	await _keys([KEY_D, KEY_D, KEY_D, KEY_F])
	is_right = is_right and Story.bag.size() == 3
	await _keys([KEY_F])
	is_right = is_right and Story.bag.size() == 2 and Story.shards == 11 + 2
	run._check("碎屑加得上詞綴，拆解要按兩次", is_right, "%d 個碎屑" % Story.shards)
	await _check_pointer(chest)
	_check_taps(chest)
	await _keys([KEY_ESCAPE])
	is_right = not run._shop.is_viewing()
	Gear.take_off(2)
	await run._physics(2)
	run._check("離開木箱，脫掉傳奇就換回來", is_right and run._shop.hero.sheet == Gear.HERO)


## 晃滑鼠不出聲；翻一格響一聲，放開按鍵不再響。
func _check_taps(chest: GearView) -> void:
	var slide := InputEventMouseMotion.new()
	var heard := Sounds.count
	for index: int in 30:
		slide.position = Vector2(2 + index % 3, 2)
		run._shop._unhandled_input(slide)
	var is_right := Sounds.count == heard
	Sounds._next.clear()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_D
	key.keycode = KEY_D
	var before := chest.index
	for is_down: bool in [true, false]:
		key.pressed = is_down
		run._shop._unhandled_input(key)
	is_right = is_right and chest.index != before and Sounds.count == heard + 1
	run._check("介面真的有反應才出聲", is_right, "%d 聲" % (Sounds.count - heard))


func _check_pointer(chest: GearView) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = chest._cell_box(0).get_center()
	chest.handle(click)
	var is_right := chest.index == 0 and chest.is_acting
	click.position = chest._act_box(5).get_center()
	chest.handle(click)
	is_right = is_right and Story.worn[0] != null
	click.position = chest._act_box(0).get_center()
	chest.handle(click)
	is_right = is_right and Story.worn[0] == null and Story.bag.size() == 3
	run._check("滑鼠點得到，穿著的不能直接拆", is_right)
	# 滑鼠連點兩下拆解：第二下不算。換一件之後，動作回到第一個。
	click.position = chest._cell_box(6).get_center()
	chest.handle(click)
	click.position = chest._act_box(5).get_center()
	chest.handle(click)
	click.double_click = true
	chest.handle(click)
	is_right = Story.bag.size() == 3 and chest._is_sure
	click.double_click = false
	click.position = chest._cell_box(7).get_center()
	chest.handle(click)
	is_right = is_right and chest.act == 0 and chest.is_acting
	run._check("連點兩下不會拆掉，換一件不會沿用上次的動作", is_right)
	chest.is_acting = false
	var reached: Dictionary[int, bool] = {}
	var queue: Array[int] = [0]
	while not queue.is_empty():
		var now: int = queue.pop_back()
		if reached.has(now):
			continue
		reached[now] = true
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			chest.index = now
			chest.steer(way)
			queue.append(chest.index)
	run._check("只用方向鍵，六格和箱子每格都選得到", reached.size() == 30, str(reached.size()))
	chest.index = 0


func _keys(codes: Array[Key]) -> void:
	for code: Key in codes:
		run._press(code)
		await run._frames(2)


## 打倒守門的一定掉，撿起來，驚醒後在箱子裡，重打不會再掉。
func _check_loot() -> void:
	Story.reset()
	Story.accept(Commission.main(&"ines"))
	await run._open_dream()
	var room := run._room
	var fall := _kill_all(room)
	var is_right := fall.size() >= 1 and fall.size() == room._loot.size()
	var tall := room._loot.filter(func(loot: TdLoot) -> bool: return loot.id == "guard_0")
	is_right = is_right and tall.size() == 1
	Story.bag.resize(0)
	for index: int in Gear.RULES.bag_size:
		Story.bag.append(forge(&"ring", []))
	room.player.place(tall[0].ground)
	room.advance(0.01)
	is_right = is_right and room.story.loot.is_empty() and tall[0] in room._loot
	Story.bag.clear()
	room.advance(0.01)
	is_right = is_right and room.story.loot.has("guard_0")
	run._check("守門的一定掉裝備，走過去撿，木箱滿了就留在地上", is_right, str(fall))
	var taken := room.story.loot.size()
	room.story.wake()
	is_right = Story.bag.size() == taken and Story.job.looted.has("guard_0")
	await run._open_dream()
	var again := _kill_all(run._room)
	is_right = is_right and "guard_0" not in again and again.size() == fall.size() - taken
	run._check("驚醒也留著，同一張單重打不會再掉", is_right, str(again))
	run._room.build_arena(11)
	while run._room.is_building:
		await run.get_tree().process_frame
	await run._frames(2)
	run._room.advance(4.0)
	run._room.boss.health = 1.0
	run._room.player.place(run._room.boss.ground + Vector2(70, 40))
	var hit := HitInfo.new()
	hit.amount = 99.0
	run._room.boss.receive(hit, Vector2.RIGHT)
	var kings := run._room._loot.size()
	await run._seconds(1.2)
	Story.set_crisp(false)
	await run._seconds(0.3)
	await run._shot("21_loot")
	run._check("王掉兩件", kings == 2, "%d 件" % kings)


## 整趟：打倒王、撿起來、走出門、關掉重開，一件都不能少，也不能再撿一次。
func _check_trip() -> void:
	run._clear_saves(PATH)
	Story.reset()
	Story.save_path = PATH
	Story.accept(Commission.main(&"ines"))
	await run._open_dream()
	var room := run._room
	_kill_all(room)
	var fell := room._loot.size()
	for loot: TdLoot in room._loot.duplicate():
		room.player.place(loot.ground)
		room.advance(0.001)
	var is_right := room._loot.is_empty() and room.story.loot.size() == fell
	room.shards = 3
	await room.story.pass_door()
	run._fell(room.boss)
	await run._pick_side(TdVerdict.Side.STRIKE)
	fell += room._loot.size()
	for loot: TdLoot in room._loot.duplicate():
		room.player.place(loot.ground)
		room.advance(0.001)
	await room.story.pass_door()
	# 王倒下掉的夜班鞋直接穿上，其他進木箱。
	is_right = is_right and Story.bag.size() == fell - 1 and Story.shards == 3
	is_right = is_right and Story.worn[2].base.id == &"night_shoes_found"
	var before := _written()
	Story.reset()
	is_right = is_right and Story.load_game() and _written() == before
	is_right = is_right and Story.job.looted.size() == fell and Story.job.looted.has("boss_0")
	run._check("打完整趟關掉重開，撿到的都在，也記得撿過", is_right, "%d 件" % fell)
	Story.take_shards(3)
	is_right = Story.shards == 3
	Story.take_shards(5)
	is_right = is_right and Story.shards == 5
	Story.worn[2] = forge(&"lace", [])
	while Story.bag.size() < Gear.RULES.bag_size:
		Story.bag.append(forge(&"ring", []))
	is_right = is_right and Gear.take_off(2) != "" and Story.worn[2] != null
	Story.settle(DreamRecord.Fate.RETURNED)
	var last := Story.bag.size() - 1
	is_right = is_right and last == Gear.RULES.bag_size and Story.bag[last].base.is_legend
	is_right = is_right and Gear.scrap(last) != "" and Story.bag.size() == last + 1
	run._check("碎屑不重給；箱子滿了夜班鞋也不會不見，傳奇拆不掉", is_right)
	run._clear_saves(PATH)
	Story.save_path = ""


func _kill_all(room: TdRoom) -> Array[String]:
	for enemy: TdEnemy in room.enemies():
		var hit := HitInfo.new()
		hit.amount = 99999.0
		while enemy.is_alive():
			enemy.receive(hit, Vector2.RIGHT)
			hit.amount = 99999.0
	var ids: Array[String] = []
	for loot: TdLoot in room._loot:
		ids.append(loot.id)
	return ids


func _check_effects() -> void:
	Story.reset()
	var gem := DreamRecord.new()
	gem.fate = DreamRecord.Fate.KEPT
	gem.gift = &"again"
	gem.linked = &"bell"
	Story.records.append(gem)
	Story.worn = [
		forge(&"wick", [&"weapon", &"level_all", &"support", &"count", &"area", &"speed"]),
		forge(&"pin", [&"tough", &"sleep", &"cooldown"]), forge(&"lace", [&"move", &"dodge", &"riposte"]),
		forge(&"ring", [&"level_spell", &"spell"]), forge(&"stub", [&"crit_damage", &"calm"]),
		forge(&"tooth", [&"brave", &"vision", &"desire", &"fear"]),
	]
	Story.accept(Commission.main(&"ines"))
	await run._open_dream()
	var player := run._room.player
	var found: Array[float] = [
		player.tuning.weapon_damage, player.powers[&"bell"], player.powers[&"ticket"],
		player.powers[&"lantern"], player.max_health, player.links_of(&"bell").scale,
	]
	var brave := 20.0 * Damage.BRAVE_SLEEP
	var hoped: Array[float] = [35.0, 1.3, 1.1, 1.04, 150.0 + brave, 1.2]
	var is_right := true
	for index: int in hoped.size():
		is_right = is_right and is_equal_approx(found[index], hoped[index])
	var base := load("res://data/player_tuning.tres") as PlayerTuning
	is_right = is_right and base.weapon_damage == 20.0 and Story.talents.total(&"weapon") == 0.0
	run._check("武器基礎、技能等級、輔助等級、睡意上限進夢生效", is_right, str(found))
	var wear := player.talents
	is_right = is_equal_approx(wear.cooldown(), 0.88) and is_equal_approx(wear.taken_damage(), 0.88)
	is_right = is_right and is_equal_approx(wear.speed(), 1.12 + 20.0 * Damage.CALM_SPEED)
	is_right = is_right and is_equal_approx(wear.total(&"move"), 0.15)
	is_right = is_right and player.skills[0].count() == player.skills[0].data.count + 1
	is_right = is_right and is_equal_approx(player.skills[1].reach(), 2.5 * 1.2 * 32.0)
	player.skills[0].release()
	var thrown := player.get_parent().get_children().filter(
		func(node: Node) -> bool: return node is TdTicket
	)
	run._check("多丟一個、範圍變大、冷卻和減傷生效", is_right and thrown.size() == 4)
	_check_blows(run._room)
	_check_triggers(run._room)


## 數字對了還不夠，真的要打在敵人身上。
func _check_blows(room: TdRoom) -> void:
	var player := room.player
	var foe := room.enemies()[0]
	foe.max_health = 9999.0
	player.talents._sums.erase(&"crit_rate")
	player.tuning.crit_base = 0.0
	var bell := player.skills[1] as SkillBell
	# 平常 2.5 格打不到、加大之後打得到的距離。
	foe.place(player.ground + Vector2(bell.data.radius * TdMap.TILE + foe.radius * 0.5 + 6.0, 0))
	foe.map = null
	player.map = null
	var hurt := func(boost: float) -> float:
		foe.health = 9999.0
		player._last_hit.clear()
		bell.ring(player.ground, false, boost)
		foe._panic.clear()
		return 9999.0 - foe.health
	bell.data = bell.data.duplicate()
	bell.data.crit_base = 0.0
	var plain: float = hurt.call(0.0)
	var walked: float = hurt.call(0.6)
	player.talents.rush = 0.4
	var rushed: float = hurt.call(0.0)
	player.talents.rush = 0.0
	var is_right := plain > 0.0 and is_equal_approx(walked, plain * 1.6) and rushed > plain * 1.1
	run._check("範圍變大真的打得到，閃避反擊和夜班鞋真的加傷害", is_right,
		"%.1f、%.1f、%.1f" % [plain, walked, rushed])
	# 帶加成丟出去之後又放了一次，先丟的不能被蓋掉。
	var ticket := TdTicket.new()
	ticket.skill = player.skills[0] as SkillTicket
	ticket.stride = 0.6
	ticket.skill.stride = 0.0
	ticket.skill.data = ticket.skill.data.duplicate()
	ticket.skill.data.crit_base = 0.0
	room.world.add_child(ticket)
	var stuck: Array[float] = []
	for boost: float in [0.6, 0.0]:
		ticket.stride = boost
		foe.health = 9999.0
		player._last_hit.clear()
		ticket._stick(foe)
		stuck.append(9999.0 - foe.health)
	ticket.free()
	is_right = is_equal_approx(stuck[0], stuck[1] * 1.6)
	run._check("先丟出去的當票留著自己的夜班鞋加成", is_right, str(stuck))
	foe.map = room.map
	player.map = room.map
	foe.max_health = 60.0
	foe.health = 60.0


func _check_triggers(room: TdRoom) -> void:
	var player := room.player
	player.press_dodge()
	player.tick(0.016)
	player.tick(0.016)
	var rush := player.talents.rush
	for index: int in 30:
		player.tick(0.12)
	var is_right := is_equal_approx(rush, 0.4) and player.talents.rush == 0.0
	var free := 0
	player.talents._sums[&"free"] = 5.0
	for index: int in 400:
		player.skills[2].start()
		free += int(player.skills[2].cooldown_left == 0.0)
		player.skills[2].abort()
	is_right = is_right and free > 110 and free < 210
	run._check("閃避反擊 3 秒後停，不進冷卻最多四成", is_right, "%d／400" % free)
	var foe := room.enemies()[0]
	foe.place(player.ground + Vector2(40, 0))
	var before := foe.health
	player.talents._sums[&"shock"] = 1.0
	var hit := HitInfo.new()
	hit.amount = 5.0
	is_right = player.receive(hit, Vector2.LEFT) and foe._knockback.x > 200.0 and foe.health == before
	run._check("受傷時震開身邊的敵人，不造成傷害", is_right, str(foe._knockback))
	player.health = 50.0
	player.talents._sums[&"drain"] = 6.0
	player.talents._sums[&"blast"] = 9.0
	var count := room.enemies().size()
	_kill_all(room)
	var blasts := room.world.get_children().filter(func(node: Node) -> bool: return node is TdBlast)
	is_right = is_equal_approx(player.health, minf(50.0 + 6.0 * count, player.max_health))
	is_right = is_right and blasts.size() > 0 and blasts.size() < count
	run._check("打倒敵人恢復睡意、機率爆開", is_right, "%d 隻爆 %d 隻" % [count, blasts.size()])
