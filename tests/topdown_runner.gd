# gdlint: disable=max-file-lines
extends Node
## 斜俯視版的自動檢查，結果寫到 tests/output/result_topdown.txt。

const BossBot := preload("res://tests/boss_bot.gd")
const ROOM := preload("res://scenes/topdown_test.tscn")
const STEP := 1.0 / 60.0
const MAP_SAMPLES := 10
const DREAMS: Array[String] = ["chased", "party", "awake", "tomorrow", "falling"]
const EXPECTED_CHECKS := 131
const OUTPUT := "res://tests/output"

var _lines: Array[String] = []
var _checked := 0
var _failed := 0
var _blank_shots: Array[String] = []
var _room: TdRoom
var _player: TdPlayer


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(7)
	_test_projection()
	_test_maps()
	await _open_room()
	_test_art()
	_test_move()
	_test_swing()
	_test_enemy()
	_test_beast()
	_test_figures()
	_test_guard_fights_back()
	_test_teeth()
	_test_panic()
	_test_shadow()
	_test_chase()
	_test_cast_rules()
	_test_skill_gap()
	_test_spread()
	_test_whisper()
	_test_charm()
	_test_charm_safety()
	_test_charm_paths()
	_test_guard_charm()
	_test_pad_aim()
	await _test_hitstop()
	await _test_effects_end()
	await _test_thrower()
	_test_keeper()
	_test_packs()
	_test_chase_alone()
	_test_arena()
	_test_boss_rules()
	_test_boss_moves()
	_test_boss_details()
	_test_boss_dodgeable()
	await _test_arena_keys()
	await _test_boss_end()
	_test_boss_fight()
	_test_switch()
	await _test_exit_ghosts()
	_test_path()
	await _test_goal()
	if _checked != EXPECTED_CHECKS:
		_failed += 1
		_lines.append("[沒過] 應檢查 %d 項，只做了 %d 項" % [EXPECTED_CHECKS, _checked])
	if DisplayServer.get_name() != "headless":
		await _take_shots()
		_check("截圖都有畫出東西", _blank_shots.is_empty(), "、".join(_blank_shots))
	_lines.append("結果：%s（失敗 %d 項）" % ["全部通過" if _failed == 0 else "有項目沒過", _failed])
	var file := FileAccess.open(OUTPUT + "/result_topdown.txt", FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(_lines) + "\n")
		file.close()
	for line: String in _lines:
		print(line)
	get_tree().quit(mini(_failed, 1))


func _check(title: String, passed: bool, detail: String = "") -> void:
	_checked += 1
	if not passed:
		_failed += 1
	var mark := "[過]" if passed else "[沒過]"
	_lines.append("%s %s%s" % [mark, title, "" if detail == "" else "：" + detail])


func _open_room() -> void:
	_room = ROOM.instantiate() as TdRoom
	_room.first_seed = 11
	add_child(_room)
	var waited := 0
	while _room.is_building and waited < 1200:
		waited += 1
		await get_tree().process_frame
	_check("進遊戲時能分步產生地圖", not _room.is_building, "%d 個畫面" % waited)
	_player = _room.player
	_player.scripted = true
	_hold()


## 停掉自動更新，由測試一格一格推進。
func _hold() -> void:
	_player.set_physics_process(false)
	_room.set_physics_process(false)
	for enemy: TdEnemy in _room.enemies():
		enemy.set_physics_process(false)


func _reset() -> void:
	_room.build_now(11)
	_hold()
	_player.move_direction = Vector2.ZERO


func _step(seconds: float) -> void:
	for index: int in roundi(seconds / STEP):
		_player.tick(STEP)


## 拿一隻一般敵人放到指定位置，其他敵人移除。
func _only_enemy(at: Vector2, kind := TdEnemy.Kind.SHADE) -> TdEnemy:
	_clear_enemies()
	return _put(at - _player.ground, kind)


func _test_projection() -> void:
	var point := Vector2(123, 45)
	_check("畫面與地面座標可互換", TdMap.to_ground(TdMap.to_screen(point)).is_equal_approx(point))


func _test_maps() -> void:
	for dream: String in DREAMS:
		var theme := load("res://data/dreams/%s/theme.tres" % dream) as DreamTheme
		_check("「%s」的地塊格式正確" % theme.title, _bad_chunk(theme) == "", _bad_chunk(theme))
		_test_dream(theme)


func _bad_chunk(theme: DreamTheme) -> String:
	for chunk: DreamChunk in theme.chunks:
		for line: String in chunk.rows():
			if line.length() != chunk.size().x:
				return "%s 每行長度不同" % chunk.title
		if chunk.openings().is_empty():
			return "%s 沒有開口" % chunk.title
	return ""


func _test_dream(theme: DreamTheme) -> void:
	var made := 0
	var retries := 0
	var slowest := 0
	var total := 0
	var shortest := 9999
	var longest := 0
	var shapes: Dictionary[PackedByteArray, bool] = {}
	for map_seed: int in range(1, MAP_SAMPLES + 1):
		var layout := DreamLayout.new()
		var begin := Time.get_ticks_msec()
		layout.begin(theme, map_seed)
		var is_good := layout.finish()
		var spent := Time.get_ticks_msec() - begin
		total += spent
		slowest = maxi(slowest, spent)
		retries += layout.attempts - 1
		if not is_good:
			_lines.append("  種子 %d 失敗：%s" % [map_seed, layout.error])
			continue
		made += 1
		shapes[layout.cells] = true
		var map := TdMap.new()
		map.apply(layout, theme)
		map.update_distance(TdMap.cell_center(map.start_cell))
		shortest = mini(shortest, map.distance_at(map.exit_cell))
		longest = maxi(longest, map.distance_at(map.exit_cell))
		map.free()
	_check(
		"「%s」%d 張都走得通、都不一樣" % [theme.title, MAP_SAMPLES],
		made == MAP_SAMPLES and shapes.size() == made,
		"成功 %d 張，出口距離 %d 到 %d 格" % [made, shortest, longest]
	)
	var average := total / MAP_SAMPLES
	_check(
		"「%s」平均 3 秒內產生完" % theme.title, average < 3000,
		"平均 %d 毫秒、最慢 %d 毫秒、重試 %d 次" % [average, slowest, retries]
	)


func _test_art() -> void:
	var theme := _room.themes[0]
	var missing := ""
	for map_seed: int in range(1, MAP_SAMPLES + 1):
		var layout := DreamLayout.new()
		layout.begin(theme, map_seed)
		layout.finish()
		for house: Rect2i in layout.houses:
			for index: int in DreamScenery.HOUSE_KINDS:
				var part := "house_%dx%d_%d" % [house.size.x, house.size.y, index]
				if not theme.atlas.has_part(part):
					missing = part
	_check("每棟房子都有圖", missing == "", missing)
	_reset()
	var count := _room.lights.lamp_count()
	_check("場景裡有燈", count >= 8, "%d 盞" % count)
	_check(
		"同時計算的燈沒有超量", _room.lights.skipped_count == 0,
		"%d 盞" % _room.lights.used_count
	)


## 起點旁邊找一個夠空的方向，測移動和攻擊才不會撞到東西。
func _open_direction() -> Vector2:
	for direction: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		if _room.map.move_circle(_player.ground, direction * 112.0, 9.0).distance_to(
			_player.ground
		) > 111.0:
			return direction
	return Vector2(1, 0)


func _test_move() -> void:
	_reset()
	var open := _open_direction()
	_player.move_direction = open
	_step(0.1)
	var start := _player.ground
	_step(0.5)
	var tiles := (_player.ground - start).length() / TdMap.TILE
	_check("每秒移動 5 格", absf(tiles - 2.5) < 0.05, "半秒 %.2f 格" % tiles)
	var inside := true
	for turn: int in 8:
		_player.move_direction = Vector2.from_angle(turn * TAU / 8.0)
		for index: int in 8:
			_player.press_dodge()
			_step(0.5)
			if not _room.map.is_walkable(TdMap.cell_of(_player.ground)):
				inside = false
	_check("走路和閃避都不會穿牆", inside)
	_reset()
	start = _player.ground
	_player.aim = open
	_player.press_dodge()
	_step(0.5)
	tiles = (_player.ground - start).length() / TdMap.TILE
	_check("閃避距離 3 格", absf(tiles - 3.0) < 0.1, "%.2f 格" % tiles)


func _test_swing() -> void:
	_reset()
	var open := _open_direction()
	var enemy := _only_enemy(_player.ground + open * 36.0)
	_player.look = open
	_player.press_attack()
	_step(0.2)
	_check("打得到前面的敵人", enemy.health < enemy.max_health, "剩 %.0f" % enemy.health)
	_reset()
	enemy = _only_enemy(_player.ground - open * 36.0)
	_player.look = open
	_player.press_attack()
	_step(0.2)
	_check("打不到背後的敵人", is_equal_approx(enemy.health, enemy.max_health))


func _test_enemy() -> void:
	_reset()
	var enemy := _only_enemy(_player.ground + Vector2(36, 0))
	var waited := 0.0
	while _player.health >= _player.max_health and waited < 3.0:
		enemy.tick(STEP)
		waited += STEP
	_check("敵人預告至少 0.4 秒", waited >= 0.4 and waited < 3.0, "%.2f 秒" % waited)
	_reset()
	enemy = _only_enemy(_player.ground + Vector2(36, 0))
	while enemy.state != TdEnemy.State.WINDUP or enemy.state_time < enemy.windup_time - STEP * 2.5:
		enemy.tick(STEP)
	_player.move_direction = Vector2(0, 1)
	_player.press_dodge()
	for index: int in 20:
		_player.tick(STEP)
		enemy.tick(STEP)
	_check("抓準時機閃避不受傷", is_equal_approx(_player.health, _player.max_health))


func _test_beast() -> void:
	_reset()
	var open := _open_direction()
	var beast := _only_enemy(_player.ground + open * 100.0, TdEnemy.Kind.BEAST)
	_check("地圖上有衝撞的長角獸", beast != null)
	var waited := 0.0
	while _player.health >= _player.max_health and waited < 3.0:
		beast.tick(STEP)
		waited += STEP
	_check("長角獸預告後撞上來", waited >= 0.75 and waited < 1.5, "%.2f 秒" % waited)
	_reset()
	beast = _only_enemy(_player.ground + open * 100.0, TdEnemy.Kind.BEAST)
	while beast.state != TdEnemy.State.STRIKE:
		beast.tick(STEP)
	_player.place(_player.ground + open.orthogonal() * 48.0)
	for index: int in 40:
		beast.tick(STEP)
	_check("往旁邊讓開就撞不到", is_equal_approx(_player.health, _player.max_health))


## 一直按住攻擊，守門的也要能還手。
func _test_guard_fights_back() -> void:
	_reset()
	var open := _open_direction()
	var foe := _only_enemy(_player.ground + open * 44.0, TdEnemy.Kind.GUARD)
	foe.max_health = 9999.0
	foe.health = foe.max_health
	_player.look = open
	_player.attack_held = true
	var waited := 0.0
	while _player.health >= _player.max_health and waited < 8.0:
		_player.tick(STEP)
		foe.tick(STEP)
		waited += STEP
	_player.attack_held = false
	_check("守門的被連打也會還手", waited < 8.0, "%.1f 秒" % waited)


## 正式場景和灰模之間來回換，材質和燈都要正確。
func _test_switch() -> void:
	_reset()
	var lamps := _room.lights.lamp_count()
	var is_right := _room.map.material != null and _room.post.visible
	_room.dream_index = 1
	_reset()
	is_right = is_right and _room.map.material == null and not _room.post.visible
	_room.dream_index = 0
	_reset()
	is_right = is_right and _room.map.material != null and _room.post.visible
	_check("換夢再換回來，場景和燈都正確", is_right and _room.lights.lamp_count() == lamps)


func _test_exit_ghosts() -> void:
	_reset()
	_room.guard.receive(_big_hit(), Vector2.RIGHT)
	_player.place(TdMap.cell_center(_room.map.exit_cell))
	_player.press_dodge()
	_player.tick(STEP)
	_room.advance(STEP)
	var before := _room.world.get_child_count()
	_room.set_physics_process(true)
	for index: int in 20:
		await get_tree().physics_frame
	_room.set_physics_process(false)
	var after := _room.world.get_child_count()
	_check("閃避進出口後不會一直長出殘影", _room.finished and after <= before, "%d → %d" % [before, after])


func _big_hit() -> HitInfo:
	var hit := HitInfo.new()
	hit.amount = 99999.0
	return hit


func _test_figures() -> void:
	var problems := ""
	var needed: Dictionary[FigureSheet, Array] = {
		TdRoom.HERO: ["idle", "walk", "attack_1", "attack_2", "attack_3", "dodge", "hurt", "down",
			"throw", "cast", "whisper"],
		TdRoom.SHADE: ["idle", "walk", "windup", "strike", "stagger"],
		TdRoom.BEAST: ["idle", "walk", "windup", "strike", "stagger"],
		TdRoom.GUARD: ["idle", "walk", "windup", "strike", "stagger"],
		TdRoom.SHEETS[TdEnemy.Kind.THROWER]: ["idle", "walk", "windup", "strike", "stagger"],
		TdRoom.SHEETS[TdEnemy.Kind.KEEPER]: [
			"idle", "walk", "windup", "strike", "swing", "stagger"],
		TdRoom.STEPS: ["idle", "walk", "run", "stomp", "sweep", "trip", "down"],
	}
	for sheet: FigureSheet in needed:
		var area := Rect2(Vector2.ZERO, sheet.color.get_size())
		for action: String in needed[sheet]:
			if not sheet.actions.has(action):
				problems = "缺少 %s" % action
				continue
			var last := sheet.count(action) - 1
			if not area.encloses(sheet.region(action, last, FigureSheet.DIRECTIONS - 1)):
				problems = "%s 超出圖集" % action
	_check("角色動作圖齊全", problems == "", problems)


func _test_path() -> void:
	_reset()
	var far := _room.map.exit_cell
	var enemy := _only_enemy(TdMap.cell_center(far))
	enemy._enter(TdEnemy.State.APPROACH)
	_room.map.update_distance(_player.ground)
	var before := _room.map.distance_at(far)
	var waited := 0.0
	while enemy.state == TdEnemy.State.APPROACH and waited < 60.0:
		enemy.tick(STEP)
		waited += STEP
	_check("敵人會繞過牆找到主角", enemy.state == TdEnemy.State.WINDUP, "%d 格，%.0f 秒" % [before, waited])

	_reset()
	var guard := _room.guard
	guard.place(TdMap.cell_center(far))
	guard._enter(TdEnemy.State.APPROACH)
	for other: TdEnemy in _room.enemies():
		if other != guard:
			other.get_parent().remove_child(other)
			other.queue_free()
	_room.map.update_distance(_player.ground)
	waited = 0.0
	while guard.state == TdEnemy.State.APPROACH and waited < 80.0:
		guard.tick(STEP)
		waited += STEP
	_check("守門的不會卡在門口", guard.state == TdEnemy.State.WINDUP, "%.0f 秒" % waited)


func _test_goal() -> void:
	_reset()
	_player.place(_room.exit_marker.ground)
	_room.advance(STEP)
	_check("守門的還在就出不去", not _room.finished)
	var hit := HitInfo.new()
	hit.amount = 9999.0
	_room.guard.receive(hit, Vector2.ZERO)
	_room.advance(STEP)
	_check("打倒守門的就能離開", _room.finished)
	await get_tree().process_frame
	_reset()
	await get_tree().process_frame
	await get_tree().process_frame
	_hold()
	_check("換地圖後可以再玩", not _room.finished and _player.is_alive())


## 把幾隻一般敵人擺在主角旁邊，其他移除。血很多，不會提早倒下。
func _gather(offsets: Array[Vector2]) -> Array[TdEnemy]:
	_clear_enemies()
	var kept: Array[TdEnemy] = []
	for offset: Vector2 in offsets:
		var enemy := _put(offset, TdEnemy.Kind.SHADE)
		enemy.max_health = 9999.0
		enemy.health = enemy.max_health
		kept.append(enemy)
	return kept


func _clear_enemies() -> void:
	for enemy: TdEnemy in _room.enemies():
		enemy.get_parent().remove_child(enemy)
		enemy.queue_free()


## 在主角旁邊放一隻指定的敵人。
func _put(offset: Vector2, kind: TdEnemy.Kind) -> TdEnemy:
	var enemy := _room._spawn_enemy(_player.ground + offset, kind)
	enemy.set_physics_process(false)
	if kind == TdEnemy.Kind.GUARD:
		_room.guard = enemy
	return enemy


## 主角、牙齒、黑影一起往前推。敵人不動。
func _play(seconds: float) -> void:
	for index: int in roundi(seconds / STEP):
		_player.tick(STEP)
		for child: Node in _room.world.get_children():
			if child.is_queued_for_deletion():
				continue
			if child is TdTooth:
				(child as TdTooth).advance(STEP)
			elif child is TdPool:
				(child as TdPool).advance(STEP)
			elif child is TdWhisper:
				(child as TdWhisper).advance(STEP)
			elif child is TdHazard:
				(child as TdHazard).advance(STEP)
			elif child is TdLob:
				(child as TdLob).advance(STEP)


func _count_nodes(is_kind: Callable) -> int:
	var total := 0
	for child: Node in _room.world.get_children():
		if not child.is_queued_for_deletion() and is_kind.call(child):
			total += 1
	return total


func _test_teeth() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 26.0])
	_player.look = open
	_player.press_skill(0)
	_play(0.6)
	var near := foes[0].panic_count()
	_check("碎牙散射貼臉 8 顆全中，疊 8 層恐慌", near == 8, "%d 層" % near)
	_reset()
	foes = _gather([open * 108.0])
	_player.look = open
	_player.press_skill(0)
	_play(1.0)
	var far := foes[0].panic_count()
	_check("站遠就只中幾顆", far >= 1 and far <= 4, "%d 層" % far)
	var is_tooth := func(node: Node) -> bool: return node is TdTooth
	_check("牙齒飛完會消失", _count_nodes(is_tooth) == 0)


func _test_panic() -> void:
	_reset()
	var foe := _gather([_open_direction() * 90.0])[0]
	foe.add_panic(1, 100.0)
	for index: int in 300:
		foe._tick_panic(STEP)
	var lost := foe.max_health - foe.health
	_check("恐慌一層 4 秒總共造成 48%", absf(lost - 48.0) < 0.5, "%.1f" % lost)
	_check("恐慌 4 秒後消失", foe.panic_count() == 0)
	foe.add_panic(15, 10.0)
	foe.add_panic(1, 100.0)
	var strongest := 0.0
	for layer: Vector2 in foe.panic_layers():
		strongest = maxf(strongest, layer.x)
	var is_capped := foe.panic_count() == 10 and is_equal_approx(strongest, 12.0)
	_check("恐慌最多 10 層，強的會換掉弱的", is_capped, "%d 層" % foe.panic_count())


func _test_shadow() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 60.0, open * 110.0])
	_player.look = open
	_player.target_point = foes[0].ground
	_player.press_skill(1)
	_play(5.2)
	var lost := foes[0].max_health - foes[0].health
	var expected := _player.tuning.weapon_damage * 0.5 * 4.0
	_check("黑影蔓延 4 秒造成 200%", absf(lost - expected) < 1.0, "%.1f，應為 %.1f" % [lost, expected])
	var is_pool := func(node: Node) -> bool: return node is TdPool
	_check("黑影時間到會消失", _count_nodes(is_pool) == 0)
	_reset()
	foes = _gather([open * 60.0, open * 60.0 + open.orthogonal() * 78.0])
	foes[0].add_panic(5, 20.0)
	foes[0].receive(_big_hit(), open)
	var without := foes[1].panic_count()
	_reset()
	foes = _gather([open * 60.0, open * 60.0 + open.orthogonal() * 78.0])
	foes[0].add_panic(5, 20.0)
	foes[0].stain(1.0)
	foes[0].receive(_big_hit(), open)
	_check(
		"沾到黑影倒下才會把恐慌傳出去", without == 0 and foes[1].panic_count() == 5,
		"沒沾到傳 %d 層，沾到傳 %d 層" % [without, foes[1].panic_count()]
	)


func _test_chase() -> void:
	_reset()
	var foes := _gather([
		Vector2(60, 0), Vector2(0, 60), Vector2(50, 50), Vector2(80, 30), Vector2(30, 90)
	])
	_player.press_skill(2)
	var was_hurt := false
	for index: int in 28:
		_player.tick(STEP)
		var hit := HitInfo.new()
		hit.amount = 10.0
		if index < 24 and _player.receive(hit, Vector2.RIGHT):
			was_hurt = true
	var struck := 0
	for foe: TdEnemy in foes:
		if foe.panic_count() == 2:
			struck += 1
	_check("貼背追擊砍到 4 個不同的敵人", struck == 4, "%d 個" % struck)
	_check("追擊途中不會受傷", not was_hurt)
	var is_safe := true
	var jumps := 0
	for map_seed: int in range(1, 9):
		_room.build_now(map_seed)
		_hold()
		for enemy: TdEnemy in _room.enemies():
			enemy.max_health = 9999.0
			enemy.health = 9999.0
		_room.map.update_distance(_player.ground)
		for enemy: TdEnemy in _room.enemies():
			_player.revive_at(enemy.ground)
			_player.press_skill(2)
			_step(0.8)
			jumps += 1
			var cell := TdMap.cell_of(_player.ground)
			if not _room.map.fits(_player.ground, 8.5) or _room.map.distance_at(cell) < 0:
				is_safe = false
	_check("追擊不會閃進牆裡或走不到的地方", is_safe, "試了 %d 次" % jumps)


func _test_cast_rules() -> void:
	_reset()
	_gather([])
	_player.press_skill(2)
	_step(0.3)
	_check("附近沒敵人時不會浪費冷卻", _player.skills[2].cooldown_left <= 0.0)
	_player.press_skill(0)
	_step(0.5)
	var after := _player.skills[0].cooldown_left
	_player.press_skill(0)
	_step(0.3)
	var is_locked := _player.state == TdPlayer.State.FREE and _player.skills[0].cooldown_left < after
	_step(4.0)
	_player.press_skill(0)
	_step(0.05)
	_check("冷卻中不能放，冷卻好才能再放", is_locked and _player.state == TdPlayer.State.CAST)
	_reset()
	_player.target_point = _player.ground + Vector2(60, 0)
	_player.press_skill(1)
	_step(0.05)
	var hit := HitInfo.new()
	hit.amount = 5.0
	_player.receive(hit, Vector2.RIGHT)
	_play(0.3)
	var is_pool := func(node: Node) -> bool: return node is TdPool
	var is_refunded := _player.skills[1].cooldown_left <= 0.5
	_check("放出來之前被打斷就放不出來", _count_nodes(is_pool) == 0 and _player.casting == null)
	_check("被打斷只罰半秒冷卻", is_refunded)


## 連按、間隔、冷卻提示。
func _test_skill_gap() -> void:
	_reset()
	var open := _open_direction()
	_gather([open * 60.0])
	_player.target_point = _player.ground + open * 60.0
	var order: Array[int] = []
	var times: Array[float] = []
	var clock := [0.0]
	var note := func(skill: Skill) -> void:
		order.append(_player.skills.find(skill))
		times.append(clock[0])
	_player.skill_used.connect(note)
	_player.press_skill(0)
	for index: int in 60:
		if index == 3:
			_player.press_skill(1)
		_player.tick(STEP)
		clock[0] += STEP
	_player.skill_used.disconnect(note)
	var gap := times[1] - times[0] if times.size() == 2 else 0.0
	_check(
		"連按兩招會照順序放，中間隔 0.45 秒",
		order == [0, 1] and gap >= 0.44 and gap <= 0.5, "%.2f 秒" % gap
	)
	_reset()
	_gather([Vector2(60, 0), Vector2(0, 60), Vector2(50, 50), Vector2(80, 30)])
	var finishes := [0]
	var count := func(_spots: Array[Vector2]) -> void: finishes[0] += 1
	_player.chase_finished.connect(count)
	_player.press_skill(2)
	_step(0.1)
	_player.press_skill(0)
	_step(1.0)
	_player.chase_finished.disconnect(count)
	_check("追擊途中按的技能會記住", _player.skills[0].cooldown_left > 0.0)
	_check("收刀特效只炸一次", finishes[0] == 1, "%d 次" % finishes[0])
	_reset()
	var denies := [0]
	var refuse := func(_skill: Skill) -> void: denies[0] += 1
	_player.skill_denied.connect(refuse)
	_player.press_skill(0)
	_step(0.6)
	_player.press_skill(0)
	_step(4.0)
	_player.skill_denied.disconnect(refuse)
	var is_quiet := _player.skills[0].cooldown_left <= 0.0
	_check("冷卻還很久就按會提示，之後不會突然放出來", denies[0] == 1 and is_quiet)
	_reset()
	_player.press_skill(0)
	_step(0.3)
	var is_waiting := _player.skill_gap_left > 0.0
	_player.press_attack()
	_step(0.04)
	_check("間隔中照樣能揮打", is_waiting and _player.state == TdPlayer.State.ATTACK)
	_reset()
	_gather([open * 60.0])
	_player.press_skill(0)
	_step(0.12)
	_player.press_skill(2)
	_player.press_dodge()
	_step(1.5)
	_check("閃避後，先前記住的技能不會把人拉回去", _player.skills[2].cooldown_left <= 0.0)
	_reset()
	_gather([open * 60.0])
	_player.press_skill(2)
	_step(0.05)
	while _player.casting != null:
		_player.tick(STEP)
	_check("收招後至少再隔 0.15 秒", _player.skill_gap_left >= 0.14, "%.2f 秒" % _player.skill_gap_left)


func _test_whisper() -> void:
	_reset()
	var open := _open_direction()
	var side := open.orthogonal() * 8.0
	var foes := _gather([open * 40.0, open * 70.0 + side, open * 100.0 - side, open * 130.0])
	_player.swap_skill()
	_player.look = open
	_player.target_point = foes[0].ground
	_player.press_skill(1)
	_play(0.8)
	var ratios: Array[float] = []
	var is_hurt := true
	for foe: TdEnemy in foes:
		ratios.append(foe.charm_ratio())
		is_hurt = is_hurt and foe.health <= foe.max_health - 23.9
	var is_rising := absf(ratios[0] - 0.5) < 0.01 and absf(ratios[1] - 0.7) < 0.01
	is_rising = is_rising and absf(ratios[2] - 0.9) < 0.01
	_check("耳語迷魂傳給 4 個人，每個都受傷", is_hurt)
	_check("越後面越著迷，第 4 個當場倒戈", is_rising and foes[3].is_charmed(), str(ratios))
	var rested := _player.skills[1].cooldown_left
	_player.swap_skill()
	var is_swapped := _player.skills[1].data.title == "黑影蔓延"
	_step(0.5)
	_player.swap_skill()
	var after := _player.skills[1].cooldown_left
	_check("換掉技能不會重置冷卻", is_swapped and after > 0.0 and after < rested)
	_reset()
	foes = _gather([
		open * 40.0, open * 64.0, open * 64.0 + side * 4.0, open * 88.0, open * 112.0
	])
	foes[1].add_charm(100.0)
	_player.target_point = foes[0].ground
	_player.press_skill(1)
	_play(0.8)
	var untouched := 0
	for foe: TdEnemy in foes:
		untouched += 1 if foe.health >= foe.max_health else 0
	var is_last := foes[1].health >= foes[1].max_health and untouched == 1
	_check("最多 4 個人，已經倒戈的排最後", is_last, "%d 個沒聽到" % untouched)
	var is_seen := true
	var jumps := [0]
	var note := func(from: Vector2, to: Vector2, _order: int) -> void:
		jumps[0] += 1
		if not _room.map.has_sight(from, to):
			jumps[0] = -9999
	_player.whispered.connect(note)
	for map_seed: int in range(1, 7):
		_room.build_now(map_seed)
		_hold()
		for enemy: TdEnemy in _room.enemies():
			enemy.max_health = 9999.0
			enemy.health = 9999.0
		for enemy: TdEnemy in _room.enemies():
			_player.revive_at(enemy.ground)
			_player.target_point = enemy.ground
			_player.press_skill(1)
			_play(0.6)
	_player.whispered.disconnect(note)
	is_seen = jumps[0] > 100
	_check("悄悄話不會穿過房子", is_seen, "跳了 %d 次" % jumps[0])
	_player.swap_skill()


func _test_charm() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 70.0, open * 106.0])
	var ends := [0]
	foes[0].charm_ended.connect(func() -> void: ends[0] += 1)
	foes[0].add_charm(100.0)
	for index: int in 175:
		foes[0].tick(STEP)
	var lost := foes[1].max_health - foes[1].health
	_check("倒戈的敵人 3 秒內至少打同伴 2 下", lost >= 59.0, "%.0f 傷害" % lost)
	for index: int in 10:
		foes[0].tick(STEP)
	_check("倒戈 3 秒後回神，只回神一次", not foes[0].is_charmed() and ends[0] == 1)
	foes[0].add_charm(100.0)
	var too_early := foes[0].is_charmed()
	foes[0].add_charm(25.0)
	_check("第二次要累積到 125", not too_early and foes[0].is_charmed())
	_reset()
	foes = _gather([open * 100.0, open * 136.0])
	foes[0].add_charm(100.0)
	foes[1]._enter(TdEnemy.State.APPROACH)
	for index: int in 80:
		foes[1].tick(STEP)
	_check("旁邊的敵人會先打叛徒", foes[0].health < foes[0].max_health)
	_reset()
	foes = _gather([open * 90.0])
	foes[0].add_charm(100.0)
	for index: int in 150:
		foes[0].tick(STEP)
	var gap := foes[0].ground.distance_to(_player.ground)
	var is_kind := is_equal_approx(_player.health, _player.max_health)
	_check("沒有同伴時會跟著主角，不動手", gap < 60.0 and is_kind, "距離 %.0f" % gap)
	foes[0].receive(_big_hit(), open)
	foes[0].tick(STEP)
	var is_gone := not foes[0].is_in_group(TdEnemy.CHARMED)
	_check("倒戈中倒下會清乾淨", is_gone and foes[0].state == TdEnemy.State.DEAD)


## 主角站在叛徒和目標中間，刀和衝撞都會掃過主角。
func _test_charm_safety() -> void:
	var is_safe := true
	var is_hitting := true
	var open := _open_direction()
	for kind: TdEnemy.Kind in [TdEnemy.Kind.SHADE, TdEnemy.Kind.BEAST]:
		_reset()
		var traitor: TdEnemy = null
		var victim: TdEnemy = null
		for enemy: TdEnemy in _room.enemies():
			if traitor == null and enemy.kind == kind:
				traitor = enemy
			elif victim == null and enemy.kind == TdEnemy.Kind.SHADE:
				victim = enemy
			else:
				enemy.get_parent().remove_child(enemy)
				enemy.queue_free()
		_player.place(_player.ground + open * 40.0)
		traitor.place(_player.ground - open * 19.0)
		victim.place(_player.ground + open * 19.0)
		victim.max_health = 9999.0
		victim.health = victim.max_health
		traitor.add_charm(100.0)
		for index: int in 120:
			traitor.tick(STEP)
		is_hitting = is_hitting and victim.health < victim.max_health
		is_safe = is_safe and is_equal_approx(_player.health, _player.max_health)
	_check("倒戈的刀和衝撞掃過主角也不會受傷", is_hitting and is_safe)
	_reset()
	var foes := _gather([open * 60.0, open * 96.0])
	foes[0].health = 36.0
	foes[0].max_health = 60.0
	foes[0].add_charm(100.0)
	foes[1]._enter(TdEnemy.State.APPROACH)
	for index: int in 150:
		for foe: TdEnemy in foes:
			foe.tick(STEP)
	_check("叛徒被還手也撐得住 2.5 秒", foes[0].is_charmed(), "剩 %.0f" % foes[0].health)
	_reset()
	foes = _gather([open * 30.0, open * 70.0])
	foes[0].add_charm(100.0)
	_player.aim_with_pad(Vector2.ZERO)
	var is_right := _player.target_point.distance_to(foes[1].ground) < 1.0
	_check("手把不會瞄準正在幫忙的敵人", is_right)


## 每張地圖都試：叛徒挑的對象一定走得到。
func _test_charm_paths() -> void:
	var tried := 0
	var stuck := 0
	for map_seed: int in range(1, 9):
		_room.build_now(map_seed)
		_hold()
		for enemy: TdEnemy in _room.enemies():
			enemy.max_health = 99999.0
			enemy.health = enemy.max_health
		for enemy: TdEnemy in _room.enemies():
			if enemy.is_guard:
				continue
			_player.revive_at(enemy.ground)
			enemy.add_charm(1000.0)
			var target := enemy._pick_target(_player)
			if target == null:
				continue
			tried += 1
			var before := target.health
			for index: int in 178:
				enemy.tick(STEP)
			# 丟鞋子的不用走過去，丟得出去就算數。
			var has_thrown := enemy is TdThrower and (enemy as TdThrower)._has_thrown
			if target.health >= before and enemy._pick_target(_player) == target and not has_thrown:
				stuck += 1
	_check("叛徒不會卡在樹和車旁邊", tried > 60 and stuck <= tried / 50, "%d 次卡 %d 次" % [tried, stuck])


func _test_guard_charm() -> void:
	_reset()
	var open := _open_direction()
	var foe := _only_enemy(_player.ground + open * 50.0, TdEnemy.Kind.GUARD)
	foe._enter(TdEnemy.State.WINDUP)
	foe.add_charm(100.0)
	var before := foe.health
	for index: int in 88:
		foe.tick(STEP)
	var lost := before - foe.health
	var is_still := foe.state == TdEnemy.State.SWOON and not foe.is_charmed()
	is_still = is_still and is_equal_approx(_player.health, _player.max_health)
	_check("守門的停手 1.5 秒，並打自己 200%", is_still and absf(lost - 40.0) < 0.1, "%.0f" % lost)
	var ends := [0]
	foe.charm_ended.connect(func() -> void: ends[0] += 1)
	for index: int in 10:
		foe.tick(STEP)
	var is_back: bool = foe.state != TdEnemy.State.SWOON and ends[0] == 1
	_reset()
	foe = _only_enemy(_player.ground + open * 50.0, TdEnemy.Kind.GUARD)
	foe.health = 30.0
	foe.add_charm(100.0)
	for index: int in 60:
		foe.tick(STEP)
	var is_open := foe.state == TdEnemy.State.DEAD and _room.exit_marker.is_open
	_check("守門的回神後恢復；打死自己門會開", is_back and is_open)


## 敵人和丟出去的東西一起往前推。鞋子的紅圈要等下一格才會出現。
func _run_mobs(foes: Array[TdEnemy], seconds: float) -> void:
	for index: int in roundi(seconds / STEP):
		for foe: TdEnemy in foes:
			if is_instance_valid(foe) and not foe.is_queued_for_deletion():
				foe.tick(STEP)
		_play(STEP)
		Feel.reset()
		if index % 6 == 0:
			await get_tree().process_frame


func _test_thrower() -> void:
	_reset()
	var open := _open_direction()
	_clear_enemies()
	var foe := _put(open * 100.0, TdEnemy.Kind.THROWER)
	foe._enter(TdEnemy.State.APPROACH)
	var foes: Array[TdEnemy] = [foe]
	await _run_mobs(foes, 3.2)
	_check("丟鞋子的會打中站著不動的人", _player.health < _player.max_health)
	_reset()
	_clear_enemies()
	foe = _put(open * 60.0, TdEnemy.Kind.THROWER)
	foe._enter(TdEnemy.State.APPROACH)
	foes = [foe]
	await _run_mobs(foes, 1.1)
	var gap := foe.ground.distance_to(_player.ground)
	_check("靠近丟鞋子的，牠會往後退", gap > 90.0 and _room.map.fits(foe.ground, 8.0), "%.0f" % gap)
	_reset()
	var pair := _gather([open * 96.0])
	foe = _put(open * 20.0, TdEnemy.Kind.THROWER)
	foe.add_charm(100.0)
	foes = [foe]
	await _run_mobs(foes, 2.6)
	var is_safe := is_equal_approx(_player.health, _player.max_health)
	_check("倒戈後改丟同伴，不丟主角", is_safe and pair[0].health < pair[0].max_health)


func _test_keeper() -> void:
	_reset()
	var open := _open_direction()
	var side := open.orthogonal()
	var foes := _gather([open * 60.0, open * 60.0 + side * 30.0, open * 70.0, open * 80.0])
	for foe: TdEnemy in foes:
		foe._enter(TdEnemy.State.APPROACH)
	var keeper := _put(open * 110.0, TdEnemy.Kind.KEEPER) as TdKeeper
	keeper._enter(TdEnemy.State.APPROACH)
	for index: int in 120:
		keeper.tick(STEP)
	var covered: Array[TdEnemy] = []
	for foe: TdEnemy in foes:
		if foe.shield > 0.0:
			covered.append(foe)
	_check("撐傘的替最多 3 個同伴加護盾", covered.size() == 3 and keeper.shield <= 0.0)
	var hit := HitInfo.new()
	hit.amount = 20.0
	hit.panic = 2
	hit.charm = 50.0
	covered[0].receive(hit, open)
	covered[0].add_panic(3, 20.0)
	var layers: Array[Vector2] = [Vector2(2.0, 4.0)]
	covered[0].catch_panic(layers)
	var is_whole := is_equal_approx(covered[0].health, covered[0].max_health)
	is_whole = is_whole and covered[0].panic_count() == 0 and covered[0].charm_ratio() <= 0.0
	_check("護盾扛住傷害，也擋掉恐慌和著迷", is_whole and is_equal_approx(covered[0].shield, 14.0))
	hit = HitInfo.new()
	hit.amount = 20.0
	covered[0].receive(hit, open)
	var lost := covered[0].max_health - covered[0].health
	_check("護盾破了，剩下的傷害會打進去", is_equal_approx(lost, 6.0), "%.0f" % lost)
	keeper.receive(_big_hit(), open)
	keeper.tick(STEP)
	_check("打倒撐傘的，護盾一起消失", covered[1].shield <= 0.0 and covered[2].shield <= 0.0)
	_reset()
	foes = _gather([open * 60.0])
	foes[0]._enter(TdEnemy.State.APPROACH)
	keeper = _put(open * 90.0, TdEnemy.Kind.KEEPER) as TdKeeper
	keeper._enter(TdEnemy.State.APPROACH)
	while not keeper._is_casting:
		keeper.tick(STEP)
	hit = HitInfo.new()
	hit.amount = 5.0
	hit.staggers = true
	keeper.receive(hit, open)
	for index: int in 20:
		keeper.tick(STEP)
	_check("舉傘時打斷牠，護盾就加不成", foes[0].shield <= 0.0)
	foes[0].receive(_big_hit(), open)
	keeper.place(_player.ground + open * 40.0)
	for index: int in 150:
		keeper.tick(STEP)
	_check("同伴都倒了，撐傘的會自己打人", _player.health < _player.max_health)


## 第一群只有最簡單的，後面 5 種都會出現。
func _test_packs() -> void:
	var seen: Dictionary[int, int] = {}
	var is_easy := true
	for map_seed: int in range(1, 9):
		_room.build_now(map_seed)
		_hold()
		_room.map.update_distance(_player.ground)
		var first := 9999
		for enemy: TdEnemy in _room.enemies():
			seen[enemy.kind] = seen.get(enemy.kind, 0) + 1
			if not enemy.is_guard and enemy.kind != TdEnemy.Kind.SHADE:
				first = mini(first, _room.map.distance_at(TdMap.cell_of(enemy.ground)))
		for enemy: TdEnemy in _room.enemies():
			var steps := _room.map.distance_at(TdMap.cell_of(enemy.ground))
			if steps < first - 6 and enemy.kind != TdEnemy.Kind.SHADE:
				is_easy = false
		is_easy = is_easy and first > 6
	_check("4 種共用怪和守門的都會出現，開頭只有最簡單的", seen.size() == 5 and is_easy, str(seen))


func _test_chase_alone() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 60.0])
	_player.press_skill(2)
	_step(0.9)
	var lost := foes[0].max_health - foes[0].health
	var is_right := foes[0].panic_count() == 5 and lost > 40.0 and lost < 72.0
	_check("只有一個敵人時連砍 4 刀，後 3 刀減半", is_right, "%.0f 傷害" % lost)


func _enter_arena(map_seed := 5) -> TdBoss:
	_room.build_arena(map_seed)
	_hold()
	_player.move_direction = Vector2.ZERO
	Feel.reset()
	return _room.boss


func _test_arena() -> void:
	var is_good := true
	var least := 999
	for map_seed: int in range(1, 7):
		var boss := _enter_arena(map_seed)
		_room.map.update_distance(_player.ground)
		is_good = is_good and boss != null and boss.state == TdEnemy.State.SLEEP
		is_good = is_good and _room.map.distance_at(TdMap.cell_of(boss.ground)) > 0
		is_good = is_good and _room.map.distance_at(_room.map.exit_cell) > 0
		for turn: int in 16:
			var way := Vector2.from_angle(TAU * turn / 16.0)
			var free := 0
			while _room.map.fits(boss.ground + way * free * 16.0, 9.0):
				free += 1
			least = mini(least, free / 2)
	_check("王的場地走得到王和門", is_good)
	_check("王的四面至少都有 5 格空地", least >= 5, "最窄 %d 格" % least)


func _test_boss_rules() -> void:
	var boss := _enter_arena()
	boss._enter(TdEnemy.State.APPROACH)
	boss._weak_clock = 99.0
	boss._stalk_for = 0.0
	for index: int in 33:
		boss.tick(STEP)
	var hit := HitInfo.new()
	hit.amount = 100.0
	hit.panic = 1
	var before := boss.health
	boss.receive(hit, Vector2.RIGHT)
	var lost := before - boss.health
	var is_plain := is_equal_approx(boss.panic_layers()[0].x, 12.0)
	var is_right := is_equal_approx(lost, 150.0) and is_plain
	_check("破綻時受傷多 50%，恐慌不會乘兩次", boss.is_weak() and is_right, "%.0f" % lost)
	boss.add_charm(500.0)
	_check("跌倒時不會被恍神打斷", boss.is_weak() and boss.state == TdEnemy.State.APPROACH)
	var weak := 0
	while boss.move == TdBoss.Move.TRIP and weak < 600:
		weak += 1 if boss.is_weak() else 0
		boss.tick(STEP)
	_check("破綻露出 2 秒，之後會站起來", weak >= 114 and weak <= 122, "%.2f 秒" % (weak * STEP))
	boss = _enter_arena()
	boss._enter(TdEnemy.State.APPROACH)
	boss._begin(TdBoss.Move.STOMP)
	boss.tick(STEP)
	var had := boss._hazards.size()
	boss.add_charm(100.0)
	_play(1.4)
	var is_safe := is_equal_approx(_player.health, _player.max_health)
	var is_clear := had == 1 and boss._hazards.is_empty()
	_check("恍神會打斷王的招式，預告也收掉", is_clear and is_safe and boss.state == TdEnemy.State.SWOON)
	boss = _enter_arena()
	boss._enter(TdEnemy.State.APPROACH)
	var was_calm := not boss.is_enraged
	hit = HitInfo.new()
	hit.amount = boss.max_health * 0.51
	boss.receive(hit, Vector2.RIGHT)
	_check("半血後才會變快", was_calm and boss.is_enraged)
	var is_gapped := true
	for turn: int in 40:
		boss._clear_hazards()
		boss._drop_steps(_player)
		for one: TdHazard in boss._hazards:
			for other: TdHazard in boss._hazards:
				if one != other and one.ground.distance_to(other.ground) < one.reach * 2.0 + 20.0:
					is_gapped = false
	boss._clear_hazards()
	_check("四面腳步之間一定有縫可以走", is_gapped)


## 站著不動讓王打，看每一招都會出、都打得到人、也不會走出場地。
func _test_boss_moves() -> void:
	var boss := _enter_arena()
	boss._rng.seed = 4
	boss._enter(TdEnemy.State.APPROACH)
	var used: Dictionary[int, int] = {}
	var hurts: Dictionary[int, int] = {}
	var is_inside := true
	var repeats := 0
	var previous := -1
	var note := func(next: TdBoss.Move) -> void:
		used[next] = used.get(next, 0) + 1
	boss.move_changed.connect(note)
	var last_move := boss.move
	for index: int in 60 * 100:
		if index == 60 * 50:
			boss.health = boss.max_health * 0.5
			boss.hurt_quietly(1.0)
			if used.has(TdBoss.Move.CROWD):
				repeats += 100
		var before := _player.health
		_player.tick(STEP)
		boss.tick(STEP)
		_advance_hazards()
		if _player.health < before:
			hurts[boss.move] = hurts.get(boss.move, 0) + 1
		_player.heal(100.0)
		Feel.reset()
		is_inside = is_inside and _room.map.fits(boss.ground, 9.0)
		if boss.move != last_move:
			last_move = boss.move
			if last_move != TdBoss.Move.STALK:
				repeats += 1 if last_move == previous else 0
				previous = last_move
		if index % 600 == 0:
			_room.effects.clear()
	var all := 0
	for option: TdBoss.Move in [
		TdBoss.Move.STOMP, TdBoss.Move.SWEEP, TdBoss.Move.CHASE, TdBoss.Move.CROWD
	]:
		all += 1 if used.get(option, 0) >= 2 and hurts.get(option, 0) >= 1 else 0
	_check("4 招都會用，站著不動每招都會中", all == 4, "用了 %s，打中 %s" % [used, hurts])
	_check("不會連續用同一招，第 4 招半血後才出現", repeats == 0, "%d 次" % repeats)
	_check("王不會走出場地", is_inside)


## 追趕只撞紅線裡的人；第三腳踩完有反擊的空檔；被自己打死也算打倒。
func _test_boss_details() -> void:
	var boss := _enter_arena()
	boss._enter(TdEnemy.State.APPROACH)
	boss.aim = Vector2(0, 1)
	_player.place(boss.ground - boss.aim * 20.0)
	boss._begin(TdBoss.Move.CHASE)
	boss._run_left = 200.0
	for index: int in 30:
		boss._run(STEP, _player)
	var is_safe := is_equal_approx(_player.health, _player.max_health)
	_player.place(boss.ground + boss.aim * 60.0)
	boss._run_left = 30.0
	for index: int in 10:
		boss._run(STEP, _player)
	is_safe = is_safe and is_equal_approx(_player.health, _player.max_health)
	_player.place(boss.ground + boss.aim * 60.0)
	boss._run_left = 120.0
	for index: int in 20:
		boss._run(STEP, _player)
	_check("追趕只撞紅線裡的人", is_safe and _player.health < _player.max_health)
	boss = _enter_arena()
	boss._enter(TdEnemy.State.APPROACH)
	boss.is_enraged = true
	boss._begin(TdBoss.Move.STOMP)
	var rest := 0
	for index: int in 400:
		boss.tick(STEP)
		_advance_hazards()
		_player.heal(100.0)
		Feel.reset()
		if boss._count >= boss.data.stomp_count and boss._hazards.is_empty():
			rest += 1
		if boss.move == TdBoss.Move.STALK:
			break
	_check("第三腳踩完有半秒可以反擊", rest * STEP >= 0.5, "%.2f 秒" % (rest * STEP))
	boss = _enter_arena()
	boss._enter(TdEnemy.State.APPROACH)
	boss.health = 30.0
	boss.add_charm(100.0)
	for index: int in 60:
		boss.tick(STEP)
	var is_down := boss.state == TdEnemy.State.DEAD and _room.exit_marker.is_open
	_check("王恍神時打死自己，門也會開", is_down)


## 只閃不打的機器人，每一招都要能毫髮無傷。
func _test_boss_dodgeable() -> void:
	for option: TdBoss.Move in [
		TdBoss.Move.STOMP, TdBoss.Move.SWEEP, TdBoss.Move.CHASE, TdBoss.Move.CROWD
	]:
		var hurts := 0
		var rounds := 0
		var boss := _enter_arena(int(option) + 1)
		boss._enter(TdEnemy.State.APPROACH)
		boss.is_enraged = true
		var bot := BossBot.new(_room)
		bot.is_pacifist = true
		for index: int in 60 * 60:
			boss._weak_clock = 0.0
			if boss.move == TdBoss.Move.STALK and boss.move_time > 0.8:
				boss._begin(option)
				rounds += 1
			var before := _player.health
			bot.think()
			_play(STEP)
			boss.tick(STEP)
			hurts += 1 if _player.health < before else 0
			_player.heal(100.0)
			Feel.reset()
			if index % 600 == 0:
				_room.effects.clear()
		_check(
			"半血後的「%s」躲得掉" % ["", "踩踏", "橫掃", "追趕", "四面腳步"][option],
			hurts <= rounds / 8, "%d 輪中 %d 下" % [rounds, hurts]
		)


## 載入到一半按 B 或換夢，都不能卡住。
func _test_arena_keys() -> void:
	_room.build_arena(1)
	_room.dream_index = 1
	_room.build(3)
	var is_plain := not _room.is_arena
	_room.build_arena(1)
	var waited := 0
	while _room.is_building and waited < 1200:
		waited += 1
		await get_tree().process_frame
	var is_done := not _room.is_building and _room.boss == null
	_room.dream_index = 0
	_reset()
	_check("載入中按 B 不會卡住", is_plain and is_done, "%d 個畫面" % waited)


func _advance_hazards() -> void:
	for child: Node in _room.world.get_children():
		var hazard := child as TdHazard
		if hazard != null and not hazard.is_queued_for_deletion():
			hazard.advance(STEP)


func _test_boss_end() -> void:
	var boss := _enter_arena()
	boss._enter(TdEnemy.State.APPROACH)
	boss._begin(TdBoss.Move.CROWD)
	boss.tick(STEP)
	boss.receive(_big_hit(), Vector2.RIGHT)
	var is_open := _room.exit_marker.is_open and boss._hazards.is_empty()
	for index: int in 150:
		boss.tick(STEP)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("打倒王門會開，預告收掉，身體會消失", is_open and not is_instance_valid(boss))
	_reset()
	_check("回到一般地圖就沒有王", _room.boss == null and _room.guard != null and not _room.is_arena)


## 機器人打三場，看打倒要多久、會不會被打死。
func _test_boss_fight() -> void:
	var times: Array[String] = []
	var is_fair := true
	var trips := 0
	for round_index: int in 3:
		var boss := _enter_arena(round_index + 1)
		boss._rng.seed = round_index + 20
		var bot := BossBot.new(_room)
		var clock := 0.0
		var hurts := 0
		var fallen := [0]
		boss.move_changed.connect(func(next: TdBoss.Move) -> void:
			if next == TdBoss.Move.TRIP:
				fallen[0] += 1)
		while is_instance_valid(boss) and boss.is_alive() and clock < 240.0:
			var before := _player.health
			bot.think()
			_play(STEP)
			boss.tick(STEP)
			hurts += 1 if _player.health < before else 0
			_player.heal(100.0)
			Feel.reset()
			clock += STEP
			if roundi(clock / STEP) % 300 == 0:
				_room.effects.clear()
		times.append("%.0f 秒、中 %d 下、破綻 %d 次" % [clock, hurts, fallen[0]])
		trips += fallen[0]
		is_fair = is_fair and clock > 35.0 and clock < 120.0 and hurts <= 12
	_player.attack_held = false
	_check("機器人打得倒王", is_fair, "；".join(times))
	_check("每場都會露出破綻", trips >= 6, "共 %d 次" % trips)
	_reset()


## 特效要自己消失；離開夢境、換地圖後畫面不能停在一半。
func _test_effects_end() -> void:
	var foes := await _all_effects()
	_check("三招特效都有出現", _count_effects() > 20, "%d 個" % _count_effects())
	for index: int in 90:
		await get_tree().process_frame
	await get_tree().create_timer(4.6).timeout
	_check("特效播完會自己消失", _count_effects() == 0, "剩 %d 個" % _count_effects())
	foes = await _all_effects()
	_player.skill_gap_left = 0.0
	_player.skills[2].cooldown_left = 0.0
	_player.press_skill(2)
	_step(0.05)
	var was_chasing := _player.casting is SkillChase
	for index: int in 12:
		await get_tree().process_frame
	was_chasing = was_chasing and _room._veil > 0.0
	_room.exit_marker.is_open = true
	_player.place(_room.exit_marker.ground)
	_room.advance(STEP)
	await get_tree().create_timer(0.6).timeout
	var is_clean := _room.finished and _count_effects() == 0 and _room._veil == 0.0
	_check("追擊途中走進門，畫面不會卡在變暗", was_chasing and is_clean)
	_reset()
	await get_tree().process_frame
	_hold()
	_check("換地圖後沒有留下特效", _count_effects() == 0 and _player.casting == null)
	_player.swap_skill()
	foes = _gather([Vector2(40, 0), Vector2(0, 40), Vector2(40, 40), Vector2(80, 40)])
	_player.target_point = foes[0].ground
	_player.press_skill(1)
	_step(0.1)
	await get_tree().create_timer(0.42).timeout
	var had_love := _count_effects() > 5
	_player.swap_skill()
	_room.exit_marker.is_open = true
	_player.place(_room.exit_marker.ground)
	_room.advance(STEP)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("耳語途中走進門，愛心和絲帶都會收掉", had_love and _count_effects() == 0)
	_reset()
	await get_tree().process_frame
	_hold()
	# 一整群沾到黑影的敵人連鎖倒下，看最慢的一格。
	foes = _gather([
		Vector2(40, 0), Vector2(0, 40), Vector2(40, 40), Vector2(70, 20), Vector2(20, 70),
		Vector2(70, 70), Vector2(90, 40), Vector2(40, 90)
	])
	for foe: TdEnemy in foes:
		foe.add_panic(8, 20.0)
		foe.stain(5.0)
	var slowest := 0
	for foe: TdEnemy in foes:
		foe.receive(_big_hit(), Vector2.RIGHT)
	Feel.reset()
	var before := Time.get_ticks_usec()
	for index: int in 30:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		slowest = maxi(slowest, now - before)
		before = now
	_check("8 隻連鎖倒下也不卡", slowest < 34000, "最慢 %.1f 毫秒" % (slowest / 1000.0))
	_reset()


## 三招都放一次，並讓畫面跑幾格。
func _all_effects() -> Array[TdEnemy]:
	_reset()
	Feel.reset()
	var foes := _gather([Vector2(66, 10), Vector2(52, 52), Vector2(8, 72), Vector2(96, 60)])
	_player.target_point = _player.ground + Vector2(56, 56)
	for number: int in 3:
		_player.press_skill(number)
		_step(0.75)
		Feel.reset()
		await get_tree().process_frame
	return foes


func _count_effects() -> int:
	var total := 0
	for node: Node in get_tree().get_nodes_in_group(TdEffects.GROUP):
		if not node.is_queued_for_deletion():
			total += 1
	return total


## 真的放一灘黑影，在裡面打倒敵人，看恐慌怎麼傳。
func _test_spread() -> void:
	_reset()
	var open := _open_direction()
	var side := open.orthogonal()
	# 甲在黑影裡，乙離甲 2.5 格，丙離乙 2.5 格、離甲 5 格。
	var foes := _gather([open * 60.0, open * 60.0 + side * 80.0, open * 60.0 + side * 160.0])
	_player.target_point = foes[0].ground
	_player.press_skill(1)
	_play(0.2)
	var first := foes[0].panic_count()
	_check("踩進黑影馬上疊 1 層並沾上", first == 1 and foes[0].is_stained(), "%d 層" % first)
	_play(2.4)
	_check("黑影每秒再疊 1 層", foes[0].panic_count() == 3, "%d 層" % foes[0].panic_count())
	var walls := _room.map
	var is_open := walls.has_sight(foes[0].ground, foes[1].ground)
	is_open = is_open and walls.has_sight(foes[1].ground, foes[2].ground)
	foes[0].receive(_big_hit(), open)
	var second := foes[1].panic_count()
	var too_far := foes[2].panic_count()
	_check("超過 3 格傳不到", second == 3 and too_far == 0, "近 %d 層、遠 %d 層" % [second, too_far])
	foes[1].receive(_big_hit(), open)
	_check(
		"恐慌會一路傳下去", foes[2].panic_count() == 3,
		"%d 層%s" % [foes[2].panic_count(), "" if is_open else "（視線被擋）"]
	)
	_reset()
	foes = _gather([open * 60.0, open * 90.0, open * 60.0 + side * 40.0])
	foes[0].add_panic(2, 20.0)
	foes[1].add_panic(2, 20.0)
	foes[2].add_panic(2, 20.0)
	for foe: TdEnemy in foes:
		foe.stain(3.0)
	foes[0].receive(_big_hit(), open)
	foes[1].receive(_big_hit(), open)
	_check("來回傳染不會越傳越多層", foes[2].panic_count() == 2, "%d 層" % foes[2].panic_count())
	_check("黑影不會穿過房子傷到另一邊", _shadow_stays_outside())


## 在牆的一側放黑影，另一側的敵人不能受傷。
func _shadow_stays_outside() -> bool:
	var tried := 0
	var is_blocked := true
	for number: int in 20:
		_room.dream_index = number % DREAMS.size()
		_room.build_now(number + 1)
		_hold()
		var foe := _gather([Vector2.ZERO])[0]
		for y: int in range(1, _room.map.size.y - 1):
			for x: int in range(1, _room.map.size.x - 1):
				for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var near := Vector2i(x, y) - way
					var far := Vector2i(x, y) + way
					if not (_room.map.is_walkable(near) and _room.map.is_walkable(far)):
						continue
					if _room.map.has_sight(TdMap.cell_center(near), TdMap.cell_center(far)):
						continue
					tried += 1
					foe.place(TdMap.cell_center(far))
					is_blocked = is_blocked and not _shadow_reaches(near, foe)
	_room.dream_index = 0
	_lines.append("  隔牆放黑影試了 %d 次" % tried)
	return is_blocked and tried >= 5


func _shadow_reaches(cell: Vector2i, foe: TdEnemy) -> bool:
	var pool := TdPool.new()
	pool.skill = _player.skills[1]
	pool.place_at(TdMap.cell_center(cell), _room.map)
	_room.world.add_child(pool)
	for index: int in 20:
		pool.advance(STEP)
	_room.world.remove_child(pool)
	pool.queue_free()
	return foe.panic_count() > 0 or foe.health < foe.max_health


func _test_pad_aim() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 34.0])
	_player.move_direction = -open
	_player.aim_with_pad(Vector2.ZERO)
	var is_near := _player.target_point.distance_to(foes[0].ground) < 1.0
	_check("手把一邊後退也會瞄準貼身的敵人", is_near and _player.look.dot(open) > 0.9)
	_player.aim_with_pad(-open)
	_check("推右搖桿就照推的方向", _player.look.dot(-open) > 0.99)
	_player.move_direction = Vector2.ZERO


## 用真的時間跑，牙齒全中時停頓不能太久。
func _test_hitstop() -> void:
	_reset()
	Feel.reset()
	var open := _open_direction()
	var foes := _gather([open * 26.0])
	_player.look = open
	_player.press_skill(0)
	_player.set_physics_process(true)
	var frozen := 0
	var release_at := -1
	for index: int in 40:
		await get_tree().physics_frame
		if Feel.is_frozen():
			frozen += 1
		if release_at < 0 and _player.casting != null and _player.casting.released:
			release_at = index
	_player.set_physics_process(false)
	var count := foes[0].panic_count()
	_check("8 顆全中只停頓一下", count == 8 and frozen <= 6, "%d 層，停 %d 格" % [count, frozen])
	Feel.reset()
	var slowest := 0
	for number: int in 2:
		_reset()
		_gather([open * 90.0])
		_player.press_skill(number)
		var ticks := 0
		while not _player.skills[number].released or ticks == 0:
			_player.tick(STEP)
			ticks += 1
			if ticks > 60:
				break
		slowest = maxi(slowest, ticks)
	_check("按下到放出不超過 0.1 秒", slowest <= 6, "%d 格" % slowest)
	_reset()
	foes = _gather([open * 60.0])
	foes[0].add_panic(5, 0.0)
	var crit_was := _player.skills[2].data.crit_base
	_player.skills[2].data.crit_base = 0.0
	_player.press_skill(2)
	_step(0.1)
	_player.skills[2].data.crit_base = crit_was
	var lost := foes[0].max_health - foes[0].health
	_check("5 層恐慌時，追擊一刀多 50%", absf(lost - 24.0) < 0.6, "%.1f，應為 24" % lost)
	_reset()
	_player.press_skill(0)
	_step(0.12)
	_player.press_dodge()
	_step(0.05)
	_check("收招可以用閃避取消", _player.state == TdPlayer.State.DODGE)


## 王的每一招各拍一張。
func _shoot_boss() -> void:
	_room.hud.visible = true
	var moments := [
		["b1_stalk", TdBoss.Move.STALK, 0.7], ["b2_stomp", TdBoss.Move.STOMP, 0.45],
		["b3_slam", TdBoss.Move.STOMP, 0.95], ["b4_sweep", TdBoss.Move.SWEEP, 0.6],
		["b5_chase", TdBoss.Move.CHASE, 0.85], ["b6_trip", TdBoss.Move.TRIP, 1.4],
		["b7_crowd", TdBoss.Move.CROWD, 1.05],
	]
	for moment: Array in moments:
		var boss := _enter_arena()
		_player.place(boss.ground + Vector2(70, 90))
		_room.map.reveal(_player.ground)
		boss._enter(TdEnemy.State.APPROACH)
		boss.aim = (_player.ground - boss.ground).normalized()
		boss.is_enraged = moment[1] == TdBoss.Move.CROWD
		boss._begin(moment[1])
		for index: int in roundi(float(moment[2]) / STEP):
			boss.tick(STEP)
			_advance_hazards()
			await get_tree().process_frame
		Feel.freeze(3.0)
		await _shot(moment[0])
		Feel.reset()
	_reset()


## 每招各拍幾張。凍住時間，截圖才停在要看的那一刻。
func _shoot_skills() -> void:
	_room.hud.visible = true
	var spread: Array[Vector2] = [
		Vector2(66, 10), Vector2(52, 52), Vector2(8, 72), Vector2(96, 60), Vector2(60, 98)
	]
	for moment: Array in [[0, 0.1], [0, 0.2], [1, 0.12], [1, 1.2], [2, 0.03], [2, 0.3]]:
		_reset()
		Feel.reset()
		_room.map.reveal(_player.ground)
		_gather(spread)
		_player.look = Vector2(1, 1).normalized()
		_player.target_point = _player.ground + Vector2(56, 56)
		_player.press_skill(moment[0])
		_play(moment[1])
		# 特效跟著畫面走，要真的跑幾格才拍得到。
		for index: int in roundi(minf(moment[1], 0.25) * 60.0) + 2:
			await get_tree().process_frame
		for enemy: TdEnemy in _room.enemies():
			enemy._tick_panic(0.0)
			enemy._animate()
			enemy._bar.queue_redraw()
		Feel.freeze(3.0)
		await _shot("s%d_%d" % [int(moment[0]) + 1, roundi(float(moment[1]) * 100.0)])
	_reset()
	_room.map.reveal(_player.ground)
	var foes := _gather(spread)
	foes[1].add_panic(8, 20.0)
	foes[1].stain(1.0)
	foes[1].receive(_big_hit(), Vector2.RIGHT)
	for index: int in 11:
		await get_tree().process_frame
	Feel.freeze(3.0)
	await _shot("s4_spread")
	Feel.reset()
	_player.swap_skill()
	for moment: Array in [["s5_whisper", 0.12, 12], ["s5_ribbon", 0.4, 8], ["s5_love", 0.5, 45]]:
		_reset()
		Feel.reset()
		_room.map.reveal(_player.ground)
		_gather(spread)
		_player.look = Vector2(1, 1).normalized()
		_player.target_point = _player.ground + Vector2(56, 56)
		_player.press_skill(1)
		_play(moment[1])
		for index: int in int(moment[2]):
			for enemy: TdEnemy in _room.enemies():
				if moment[2] > 20:
					enemy.tick(STEP)
				enemy._animate()
			await get_tree().process_frame
		Feel.freeze(3.0)
		await _shot(moment[0])
	Feel.reset()
	_player.swap_skill()


func _take_shots() -> void:
	_reset()
	await _measure_speed()
	await _shot("t1_start")
	_surround()
	_player.look = Vector2(0.8, 0.6)
	_player.step_index = 2
	_player._start_attack(2)
	_step(_player.current_step().hit_end())
	await _shot("t2_swing")
	_reset()
	_surround()
	for turn: int in 26:
		for enemy: TdEnemy in _room.enemies():
			if enemy.ground.distance_to(_player.ground) < 160.0:
				enemy.tick(STEP)
	await _shot("t3_warning")
	_room.guard.place(TdMap.cell_center(_room.map.exit_cell) + Vector2(40, 40))
	_player.place(TdMap.cell_center(_room.map.exit_cell) + Vector2(-20, 60))
	_room.map.reveal(_player.ground)
	await _shot("t4_guard")
	await _shoot_skills()
	await _shoot_boss()
	_room.hud.visible = false
	await _shoot_areas()
	await _film_fight()
	for index: int in DREAMS.size():
		_room.hud.visible = true
		_room.camera.zoom = Vector2.ONE
		_room.dream_index = index
		_room.lights.set_enabled(true)
		_reset()
		_room.map.reveal(_player.ground)
		await _shot("d%d_%s" % [index + 1, DREAMS[index]])
		_room.hud.visible = false
		_room.lights.set_enabled(false)
		_room.show_air(false)
		var span := float(_room.map.size.x + _room.map.size.y) * TdMap.TILE
		_room.camera.zoom = Vector2.ONE * minf(620.0 / span, 320.0 / (span * 0.5))
		_player.place(TdMap.cell_center(_room.map.size / 2))
		await _shot("d%d_%s_overview" % [index + 1, DREAMS[index]])


## 每一區拍一張，看各種地面和物件。
func _shoot_areas() -> void:
	_room.dream_index = 0
	for map_seed: int in [11, 3]:
		_room.build_now(map_seed)
		var spots: Array[Vector2] = []
		for enemy: TdEnemy in _room.enemies():
			var is_new := true
			for spot: Vector2 in spots:
				is_new = is_new and spot.distance_to(enemy.ground) > 180.0
			if is_new:
				spots.append(enemy.ground)
		_hold()
		for index: int in mini(spots.size(), 8):
			_player.place(spots[index] + Vector2(-26, 30))
			if not _room.map.fits(_player.ground, 9.0):
				_player.place(spots[index])
			await _shot("p%d_%d" % [map_seed, index + 1])


## 讓主角真的打一場，每隔一段時間拍一張，檢查動作、特效和光影。
func _film_fight() -> void:
	_room.dream_index = 0
	_reset()
	_player.map = _room.map
	var spot := _player.ground
	for enemy: TdEnemy in _room.enemies():
		if not enemy.is_guard and enemy.position.distance_to(_player.position) < 500.0:
			enemy.place(spot + (enemy.ground - spot) * 0.45)
	_surround()
	for enemy: TdEnemy in _room.enemies():
		enemy.set_physics_process(true)
	_player.set_physics_process(true)
	_player.attack_held = true
	var shots := 0
	for tick: int in 300:
		var target := _closest_enemy()
		if target != null:
			_player.look = (target.ground - _player.ground).normalized()
			var gap := target.ground.distance_to(_player.ground)
			_player.move_direction = _player.look if gap > 40.0 else Vector2.ZERO
			_player.attack_held = gap < 58.0
		if target != null and tick % 60 == 20:
			_player.target_point = target.ground
			_player.press_skill(tick / 60 % 3)
		if tick % 90 == 60:
			_player.press_dodge()
		_player.heal(1.0)
		await get_tree().physics_frame
		if tick % 25 == 8:
			shots += 1
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image()
			image.save_png(ProjectSettings.globalize_path("%s/f%02d.png" % [OUTPUT, shots]))
	_hold()


func _closest_enemy() -> TdEnemy:
	var best: TdEnemy = null
	for enemy: TdEnemy in _room.enemies():
		if not enemy.is_alive():
			continue
		var gap := enemy.ground.distance_to(_player.ground)
		if best == null or gap < best.ground.distance_to(_player.ground):
			best = enemy
	return best


## 關掉垂直同步，量開關光影的速度差。
func _measure_speed() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for is_lit: bool in [true, false]:
		_room.lights.set_enabled(is_lit)
		for index: int in 20:
			await get_tree().process_frame
		var begin := Time.get_ticks_usec()
		for index: int in 120:
			await get_tree().process_frame
		var each := (Time.get_ticks_usec() - begin) / 120000.0
		var mode := "開" if is_lit else "關"
		if is_lit:
			_check("光影開著也有每秒 60 張的兩倍以上", each < 8.0, "%.2f 毫秒" % each)
		_lines.append("  光影%s：每個畫面 %.2f 毫秒，約 %d FPS" % [mode, each, roundi(1000.0 / each)])
	_room.lights.set_enabled(true)
	# 三招的特效同時在場。
	_gather([Vector2(66, 10), Vector2(52, 52), Vector2(8, 72), Vector2(96, 60)])
	_player.target_point = _player.ground + Vector2(56, 56)
	_player.press_skill(1)
	_step(0.5)
	_player.press_skill(2)
	_step(0.6)
	_player.press_skill(0)
	_step(0.3)
	var start := Time.get_ticks_usec()
	for index: int in 120:
		await get_tree().process_frame
	_lines.append("  三招特效同時在場：每個畫面 %.2f 毫秒" % ((Time.get_ticks_usec() - start) / 120000.0))
	_reset()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


## 把 4 隻敵人擺到主角旁邊。
func _surround() -> void:
	var offsets: Array[Vector2] = [
		Vector2(48, 6), Vector2(38, 38), Vector2(8, 50), Vector2(70, 40)
	]
	var index := 0
	for enemy: TdEnemy in _room.enemies():
		if enemy.is_guard or index >= offsets.size():
			continue
		enemy.place(_player.ground + offsets[index])
		index += 1


func _shot(title: String) -> void:
	for index: int in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if _looks_blank(image):
		_blank_shots.append(title)
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUTPUT, title]))


## 整張幾乎同一個顏色，代表著色器壞了或什麼都沒畫。
func _looks_blank(image: Image) -> bool:
	var colors: Dictionary[int, bool] = {}
	for y: int in range(4, image.get_height(), 24):
		for x: int in range(4, image.get_width(), 24):
			colors[image.get_pixel(x, y).to_rgba32()] = true
	return colors.size() < 6
