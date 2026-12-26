extends Node
## 每招各自近看，再連著放一次。由 record_skills.bat 錄成 tests/output/show.avi。

const BossBot := preload("res://scripts/topdown/td_bot.gd")
const Kit := preload("res://tests/kit.gd")
## 四顆輔助各接在哪一招示範。0 是揮打，之後是右鍵、Q、E。
const GEMS: Array[Array] = [["again", 0], ["again", 3], ["fear", 2], ["love", 1], ["burst", 3]]
const MOVES: Array[String] = ["潛行", "踩踏", "橫掃", "追趕", "四面腳步", "破綻"]
const NAMES: Array[String] = ["燈泡散射", "黑影蔓延", "貼背追擊"]
const PAWN_NAMES: Array[String] = ["當票飛擲", "按櫃台鈴", "蓋章重壓"]
const SPOTS: Array[Vector2] = [
	Vector2(34, 26), Vector2(70, 14), Vector2(26, 72), Vector2(74, 62), Vector2(104, 40)
]

var _room: TdRoom
var _player: TdPlayer
var _caption := Label.new()
var _fighting := false
## 要錄哪一組：pawn 基礎三招、support 輔助、gear 裝備、fear 恐懼三招、whisper 耳語迷魂、boss 打王。
## 在指令最後加 -- support 這樣指定。
var _shown := "".join(OS.get_cmdline_user_args())


func _ready() -> void:
	seed(5)
	_room = (load("res://scenes/topdown_test.tscn") as PackedScene).instantiate() as TdRoom
	_room.first_seed = 11
	add_child(_room)
	_player = _room.player
	_player.scripted = true
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_caption.position = Vector2(14, 326)
	_caption.add_theme_font_size_override("font_size", 18)
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(_caption)
	_play.call_deferred()


func _play() -> void:
	while _room.is_building:
		await get_tree().physics_frame
	_room.hud.visible = false
	_room.camera.zoom = Vector2.ONE * 2.0
	var is_pawn := _shown in ["", "pawn", "support", "gear"]
	Kit.wear(_player, Kit.PAWN if is_pawn else Kit.DREAM, Kit.DREAM_SPARE)
	if _shown == "support":
		_player.spare.clear()
		await _show_supports()
	elif _shown == "gear":
		_player.spare.clear()
		await _show_gear()
	elif _shown in ["", "pawn"]:
		_player.spare.clear()
		for index: int in PAWN_NAMES.size():
			await _show_pawn(index, 1.0)
			await _show_pawn(index, 0.3)
		await _show_chain()
	elif _shown == "boss":
		await _show_boss()
	elif _shown == "fear":
		for index: int in NAMES.size():
			await _show(index, 1.0)
			await _show(index, 0.25)
		await _show_chain()
	else:
		_player.swap_skill()
		await _show_whisper(1.0, 3.4)
		await _show_whisper(0.25, 1.3)
		await _show_guard()
		await _show_mix()
	get_tree().quit()


func _physics_process(_delta: float) -> void:
	_player.heal(5.0)
	if _fighting:
		var target := _closest()
		_player.attack_held = target != null
		if target != null:
			_aim_at(target)
			var gap := target.ground.distance_to(_player.ground)
			_player.move_direction = _player.look if gap > 40.0 else Vector2.ZERO
			_player.attack_held = gap < 56.0


func _show(index: int, speed: float) -> void:
	_arrange()
	_caption.text = NAMES[index] + ("（慢動作）" if speed < 1.0 else "")
	await _wait(0.5)
	Engine.time_scale = speed
	_aim_at(_closest())
	_player.target_point = _player.ground + Vector2(58, 46)
	if index == 0:
		_player.look = Vector2(1, 0.8).normalized()
	_player.press_skill(index)
	if index == 1:
		if speed < 1.0:
			await _wait(1.3)
		else:
			await _wait(1.6)
			_fighting = true
			await _wait(3.0)
	else:
		await _wait(1.3 if speed >= 1.0 else 1.0)
	_fighting = false
	_player.attack_held = false
	_player.move_direction = Vector2.ZERO
	Engine.time_scale = 1.0


## 三招基礎技能都有第二下，要等它發生。
func _show_pawn(index: int, speed: float) -> void:
	_arrange()
	_caption.text = PAWN_NAMES[index] + ("（慢動作）" if speed < 1.0 else "")
	await _wait(0.4)
	Engine.time_scale = speed
	_aim_at(_closest())
	if index == 2:
		_player.target_point = _player.ground + Vector2(62, 44)
	_player.press_skill(index)
	await _wait([2.9, 1.7, 1.2][index])
	Engine.time_scale = 1.0


## 四顆輔助：每顆接在一招上近看，最後接滿打一群。
func _show_supports() -> void:
	for pair: Array in GEMS:
		var gem := Links.find(StringName(pair[0]))
		var slot: int = pair[1]
		var skill := Story.LANTERN if slot == 0 else _player.skills[slot - 1].data.id
		_arrange()
		_link({skill: [gem]})
		var order := 0
		for enemy: TdEnemy in _room.enemies():
			# 示範爆開時只有一隻快倒了，才看得出是一個炸一個。
			enemy.max_health = 80.0 if gem.burst > 0.0 else 260.0
			enemy.health = enemy.max_health
			if gem.burst > 0.0 and order == 0:
				enemy.health = 40.0
			order += 1
		var title: String = "提燈揮打" if slot == 0 else _player.skills[slot - 1].data.title
		_caption.text = "%s ＋ %s" % [title, gem.title]
		await _wait(0.5)
		_aim_at(_closest())
		_player.target_point = _player.ground + Vector2(62, 44)
		if slot == 0:
			_player.press_attack()
		else:
			_player.press_skill(slot - 1)
		await _wait(5.0 if gem.charm > 0.0 else 2.4)
	_link({
		Story.LANTERN: [Links.ALL[0], Links.ALL[3]], &"ticket": [Links.ALL[2], Links.ALL[0]],
		&"bell": [Links.ALL[1], Links.ALL[0]], &"stamp": [Links.ALL[0], Links.ALL[3]]
	})
	await _show_chain()


## 掉落的四種顏色、紅鞋，再近看幾條特殊詞綴。
func _show_gear() -> void:
	_arrange()
	_caption.text = "打倒敵人會掉裝備"
	await _wait(0.6)
	var ranks: Array[int] = [0, 1, 3, 4, 2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for foe: TdEnemy in _room.enemies():
		var item := Gear.roll(rng, 3, ranks.pop_back())
		var loot := TdLoot.create(item, "", foe.ground)
		loot.position = foe.position
		foe.hurt_quietly(9999.0)
		_room.world.add_child(loot)
		_room._loot.append(loot)
		await _wait(0.25)
	await _wait(1.6)
	for index: int in 400:
		if _room._loot.is_empty():
			break
		_player.move_direction = (_room._loot[0].ground - _player.ground).normalized()
		await get_tree().physics_frame
	_player.move_direction = Vector2.ZERO
	_caption.text = "傳奇「夜班鞋」：只有傳奇會換裝"
	var red := Gear.find_base(&"night_shoes").sheet
	_player.dress(red, _room.lights.figure_material(red, true))
	for turn: int in 5:
		_player.move_direction = Vector2(1, 1).normalized().rotated(turn * PI / 2.0)
		await _wait(0.6)
	_player.move_direction = Vector2.ZERO
	await _show_affix("當票多丟 1 個", {&"count": 1.0}, 0)
	await _show_affix("鈴、印章、黑影大 40%", {&"area": 0.4}, 1)
	await _show_affix("打倒的敵人機率爆開（最高 50%）", {&"blast": 0.5}, 2)
	await _show_affix("受傷時震開身邊的敵人", {&"shock": 1.0}, -1)


func _show_affix(title: String, extra: Dictionary[StringName, float], skill: int) -> void:
	_arrange()
	_caption.text = title
	_player.talents = Talents.new().with(extra)
	for foe: TdEnemy in _room.enemies():
		foe.max_health = 36.0 if extra.has(&"blast") else 200.0
		foe.health = foe.max_health
	await _wait(0.5)
	_aim_at(_closest())
	_player.target_point = _player.ground + Vector2(62, 44)
	if skill >= 0:
		_player.press_skill(skill)
	else:
		var hit := HitInfo.new()
		hit.amount = 5.0
		_player.receive(hit, Vector2.LEFT)
	await _wait(2.6)


func _link(wanted: Dictionary) -> void:
	_player.links = {}
	for skill: StringName in wanted:
		var links := SupportSet.new()
		for gem: SupportData in wanted[skill]:
			links.add(gem)
		_player.links[skill] = links


## 機器人打一場。體力減半，影片才不會太長。
func _show_boss() -> void:
	_room.camera.zoom = Vector2.ONE
	_room.hud.visible = true
	_room.build_arena(5)
	Feel.reset()
	var boss := _room.boss
	boss.max_health *= 0.5
	boss.health = boss.max_health
	boss._rng.seed = 11
	_player.place(boss.ground + Vector2(110, 150))
	_room.map.reveal(_player.ground)
	var bot := BossBot.new(_room)
	_caption.position = Vector2(500, 326)
	await _wait(0.6)
	boss._enter(TdEnemy.State.APPROACH)
	await _wait(1.6)
	var after := 0
	while after < 210:
		if is_instance_valid(boss) and boss.is_alive():
			_caption.text = MOVES[boss.move]
		else:
			_caption.text = ""
			after += 1
		bot.think()
		await get_tree().physics_frame
	_player.attack_held = false


func _show_whisper(speed: float, seconds: float) -> void:
	_arrange()
	_caption.text = "耳語迷魂" + ("（慢動作）" if speed < 1.0 else "")
	await _wait(0.5)
	Engine.time_scale = speed
	var target := _closest()
	_aim_at(target)
	_player.press_skill(1)
	await _wait(seconds)
	Engine.time_scale = 1.0


## 守門的不會倒戈，會恍神並打自己。
func _show_guard() -> void:
	_room.build_now(11)
	Feel.reset()
	_room.map.reveal(_player.ground)
	_caption.text = "守門的：恍神，打自己一下"
	for enemy: TdEnemy in _room.enemies():
		if not enemy.is_guard:
			enemy.get_parent().remove_child(enemy)
			enemy.queue_free()
	_room.guard.place(_player.ground + Vector2(52, 44))
	_room.guard.add_charm(60.0)
	await _wait(0.4)
	_aim_at(_room.guard)
	_player.press_skill(1)
	await _wait(2.6)


## 黑影、耳語、追擊、丟燈泡接著放，看恐慌和倒戈疊在一起。
func _show_mix() -> void:
	_room.camera.zoom = Vector2.ONE
	_room.hud.visible = true
	_caption.text = ""
	_arrange()
	for enemy: TdEnemy in _room.enemies():
		enemy.max_health = 200.0
		enemy.health = 200.0
	_player.swap_skill()
	await _wait(0.4)
	_fighting = true
	for step: int in [1, -1, 1, 2, 0]:
		var target := _closest()
		if target != null:
			_aim_at(target)
		if step < 0:
			_player.swap_skill()
		else:
			_player.press_skill(step)
		await _wait(0.5)
	await _wait(5.5)
	_fighting = false


## 一直亂按三個技能，看間隔和技能列。
func _show_chain() -> void:
	_room.camera.zoom = Vector2.ONE
	_room.hud.visible = true
	_caption.text = ""
	_arrange()
	for enemy: TdEnemy in _room.enemies():
		enemy.max_health = 260.0
		enemy.health = 260.0
	await _wait(0.5)
	_fighting = true
	for index: int in 90:
		var target := _closest()
		if target != null:
			_aim_at(target)
		_player.press_skill([1, 2, 0][index % 3])
		await _wait(0.11)
	_fighting = false


func _arrange() -> void:
	_room.build_now(11)
	Feel.reset()
	_room.map.reveal(_player.ground)
	var used := 0
	for enemy: TdEnemy in _room.enemies():
		if enemy.is_guard or used >= SPOTS.size():
			enemy.get_parent().remove_child(enemy)
			enemy.queue_free()
			continue
		enemy.place(_player.ground + SPOTS[used])
		used += 1


func _aim_at(target: TdEnemy) -> void:
	if target == null:
		return
	_player.look = (target.ground - _player.ground).normalized()
	_player.target_point = target.ground


func _closest() -> TdEnemy:
	var best: TdEnemy = null
	for enemy: TdEnemy in _room.enemies():
		if not enemy.is_alive():
			continue
		var gap := enemy.ground.distance_to(_player.ground)
		if best == null or gap < best.ground.distance_to(_player.ground):
			best = enemy
	return best


## 等遊戲裡的秒數，慢動作時會跟著變慢。
func _wait(seconds: float) -> void:
	for index: int in roundi(seconds * 60.0 / Engine.time_scale):
		await get_tree().physics_frame
