# gdlint: disable=max-file-lines
extends Node
## 斜俯視版的自動檢查，結果寫到 tests/output/result_topdown.txt。

const BossBot := preload("res://scripts/topdown/td_bot.gd")
const Kit := preload("res://tests/kit.gd")
const ROOM := preload("res://scenes/topdown_test.tscn")
const STEP := 1.0 / 60.0
const MAP_SAMPLES := 12
const DREAMS: Array[String] = [
	"chased", "party", "awake", "tomorrow", "falling", "hospital", "doors",
	"notes", "office", "bus", "flower", "lotto", "poles", "road", "home"
]
## 有正式美術的地圖。
const PAINTED: Array[int] = [0, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
## 只放在沙地上的東西，別張地圖沒有沙地。
const SANDY: Array[String] = ["slide", "swing", "horse"]
const EXPECTED_CHECKS := 449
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
	# 加上 -- first、-- rest、-- mobs、-- kings 或 -- finds 只跑一份，同時跑比較快。平常不加，全部跑。
	var part := "".join(OS.get_cmdline_user_args())
	await _open_room()
	if part in ["", "first"]:
		await _run_first()
	if part in ["", "rest"]:
		await _run_rest()
	if part in ["", "mobs"]:
		await MobCheck.new(self).all()
	if part in ["", "kings"]:
		Kit.wear(_player, Kit.DREAM, Kit.DREAM_SPARE)
		await LateKingCheck.new(self).all()
	if part in ["", "finds"]:
		await FindCheck.new(self).all()
		SoundCheck.new(self).all()
	await _finish(part)


func _run_first() -> void:
	_test_projection()
	_test_maps()
	_test_art()
	_test_move()
	_test_swing()
	_test_enemy()
	_test_beast()
	_test_figures()
	_test_guard_fights_back()
	_test_bulbs()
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
	_test_ticket()
	_test_ticket_loose()
	_test_bell()
	_test_stamp()
	_test_pawn_walls()
	_test_pawn_stride()
	_test_pawn_clash()
	_test_talents()
	_test_supports()
	TriggerCheck.new(self).all()


func _run_rest() -> void:
	await RuleCheck.new(self).all()
	Kit.wear(_player, Kit.PAWN)
	await _test_pawn_feel()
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
	_test_boss_fight("機器人打得倒王", 120.0)
	Kit.wear(_player, Kit.PAWN)
	# 完全不放技能要 104 秒以上，所以 95 秒以內才代表三招有用。
	_test_boss_fight("只用開場三招也打得倒王", 95.0)
	Kit.wear(_player, Kit.DREAM, Kit.DREAM_SPARE)
	ReturnsCheck.new(self).all()
	await KingCheck.new(self).all()
	await YesterdayCheck.new(self).all()
	await AimCheck.new(self).all()
	await FxCheck.new(self).all()
	await LegendCheck.new(self).all()
	Kit.wear(_player, Kit.DREAM, Kit.DREAM_SPARE)
	_test_switch()
	await _test_exit_ghosts()
	_test_path()
	await _test_goal()


func _finish(part: String) -> void:
	if part != "":
		# 等音效播完再關，記錄檔才不會有沒釋放的警告。
		await get_tree().create_timer(1.0).timeout
	if part == "" and _checked != EXPECTED_CHECKS:
		_failed += 1
		_lines.append("[沒過] 應檢查 %d 項，只做了 %d 項" % [EXPECTED_CHECKS, _checked])
	if DisplayServer.get_name() != "headless":
		await _take_shots()
		_check("截圖都有畫出東西", _blank_shots.is_empty(), "、".join(_blank_shots))
	_lines.append("結果：%s（失敗 %d 項）" % ["全部通過" if _failed == 0 else "有項目沒過", _failed])
	var file := FileAccess.open(OUTPUT + "/result_topdown%s.txt" % part, FileAccess.WRITE)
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
	var worn: Array[String] = []
	for skill: Skill in _player.skills:
		worn.append(skill.data.title)
	_check("開場裝的是三招基礎技能", worn == ["當票飛擲", "按櫃台鈴", "蓋章重壓"], str(worn))
	Kit.wear(_player, Kit.DREAM, Kit.DREAM_SPARE)


## 停掉自動更新，由測試一格一格推進。
func _hold() -> void:
	# 檢查自己決定方向，不要幫忙對準。
	_player.has_aim_help = false
	_player.is_stick_aiming = false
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
	var forms: Dictionary[int, bool] = {}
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
		forms[layout.form] = true
		var map := TdMap.new()
		map.apply(layout, theme)
		map.update_distance(TdMap.cell_center(map.start_cell))
		shortest = mini(shortest, map.distance_at(map.exit_cell))
		longest = maxi(longest, map.distance_at(map.exit_cell))
		map.free()
	# 最後一段路只有一種走法，用挑過的幾個種子。
	var is_varied := shapes.size() == made and forms.size() == 4
	if not theme.seeds.is_empty():
		is_varied = shapes.size() == theme.seeds.size() and theme.seeds.size() >= 4
	_check(
		"「%s」%d 張都走得通、都不一樣，四種地形都有" % [theme.title, MAP_SAMPLES],
		made == MAP_SAMPLES and is_varied,
		"成功 %d 張，出口距離 %d 到 %d 格" % [made, shortest, longest]
	)
	var average := total / MAP_SAMPLES
	_check(
		"「%s」平均 3 秒內產生完" % theme.title, average < 3000,
		"平均 %d 毫秒、最慢 %d 毫秒、重試 %d 次" % [average, slowest, retries]
	)


func _test_art() -> void:
	for number: int in PAINTED:
		_room.dream_index = number
		_check_painted(_room.theme_now())
	_room.dream_index = 7
	var notes := _room.theme_now()
	var layout := DreamLayout.new()
	layout.begin(notes, 39)
	var is_right := layout.finish()
	var scenery := DreamScenery.new()
	scenery._layout = layout
	scenery._wears_out = notes.wears_out
	var near := scenery._house_name(Rect2i(layout.start_cell, Vector2i(6, 4)))
	var far := scenery._house_name(Rect2i(layout.exit_cell, Vector2i(6, 4)))
	is_right = is_right and near.ends_with("_0") and far.ends_with("_4")
	_check("便條越往裡走越空白", is_right, "%s、%s" % [near, far])
	_room.dream_index = 0
	_reset()
	var count := _room.lights.lamp_count()
	_check("場景裡有燈", count >= 8, "%d 盞" % count)
	_check(
		"同時計算的燈沒有超量", _room.lights.skipped_count == 0,
		"%d 盞" % _room.lights.used_count
	)


## 地圖上會出現的東西都要有圖：每一種大小的房子、街區有的每一樣物件。
func _check_painted(theme: DreamTheme) -> void:
	var missing: Array[String] = []
	var chunks: Array[DreamChunk] = theme.chunks.duplicate()
	chunks.append(theme.arena)
	for chunk: DreamChunk in chunks:
		var layout := DreamLayout.new()
		layout.build_arena(theme, chunk, 1)
		for house: Rect2i in layout.houses:
			for index: int in DreamScenery.HOUSE_KINDS:
				for area: Vector2i in [house.size, Vector2i(house.size.y, house.size.x)]:
					var part := "house_%dx%d_%d" % [area.x, area.y, index]
					if not theme.atlas.has_part(part):
						missing.append(part)
		if chunk.surface == "sand" and not theme.atlas.has_part("slide"):
			missing.append("%s 用了沙地" % chunk.title)
	_room.dream_index = 0
	for part: String in _room.theme_now().atlas.parts:
		if not (part.begins_with("house") or part in SANDY or theme.atlas.has_part(part)):
			missing.append(part)
	_check("「%s」的房子和物件都有圖" % theme.title, missing.is_empty(), str(missing))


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
		TdPacks.SHEETS[TdEnemy.Kind.SHADE]: ["idle", "walk", "windup", "strike", "stagger"],
		TdPacks.SHEETS[TdEnemy.Kind.BEAST]: ["idle", "walk", "windup", "strike", "stagger"],
		TdPacks.SHEETS[TdEnemy.Kind.GUARD]: ["idle", "walk", "windup", "strike", "stagger"],
		TdPacks.SHEETS[TdEnemy.Kind.THROWER]: ["idle", "walk", "windup", "strike", "stagger"],
		TdPacks.SHEETS[TdEnemy.Kind.KEEPER]: [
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
	var enemy := _room.spawn_enemy(_player.ground + offset, kind)
	enemy.set_physics_process(false)
	if kind == TdEnemy.Kind.GUARD:
		_room.guard = enemy
	return enemy


## 主角、燈泡、黑影一起往前推。敵人不動。
func _play(seconds: float) -> void:
	for index: int in roundi(seconds / STEP):
		_player.tick(STEP)
		for child: Node in _room.world.get_children():
			if child.is_queued_for_deletion():
				continue
			if child is TdBulb:
				(child as TdBulb).advance(STEP)
			elif child is TdPool:
				(child as TdPool).advance(STEP)
			elif child is TdAlarm:
				(child as TdAlarm).advance(STEP)
			elif child is TdSensor:
				(child as TdSensor).advance(STEP)
			elif child is TdWhisper:
				(child as TdWhisper).advance(STEP)
			elif child is TdHazard:
				(child as TdHazard).advance(STEP)
			elif child is TdLob:
				(child as TdLob).advance(STEP)
			elif child is TdChaser:
				(child as TdChaser).advance(STEP)
			elif child is TdTicket or child is TdBell or child is TdStamp or child is TdBlast:
				child.call(&"advance", STEP)
			elif child is TdRideBus or child is TdBus:
				child.call(&"advance", STEP)


func _count_nodes(is_kind: Callable) -> int:
	var total := 0
	for child: Node in _room.world.get_children():
		if not child.is_queued_for_deletion() and is_kind.call(child):
			total += 1
	return total


func _test_bulbs() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 26.0])
	_player.look = open
	_player.press_skill(0)
	_play(0.6)
	var near := foes[0].panic_count()
	_check("燈泡散射貼臉 8 顆全中，疊 8 層恐慌", near == 8, "%d 層" % near)
	_reset()
	foes = _gather([open * 108.0])
	_player.look = open
	_player.press_skill(0)
	_play(1.0)
	var far := foes[0].panic_count()
	_check("站遠就只中幾顆", far >= 1 and far <= 4, "%d 層" % far)
	var is_bulb := func(node: Node) -> bool: return node is TdBulb
	_check("燈泡飛完會消失", _count_nodes(is_bulb) == 0)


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


## 沒有爆擊、有很多血的敵人掉了多少。
func _lost(foe: TdEnemy) -> float:
	return foe.max_health - foe.health


func _test_ticket() -> void:
	Kit.wear(_player, Kit.PAWN, [], false)
	_reset()
	var open := _open_direction()
	# 第二隻站在旁邊，票不會飛到，引爆也不能波及。
	var foes := _gather([open * 100.0, open * 105.0 + open.orthogonal() * 42.0])
	var torn: Array[int] = []
	var note := func(_at: Vector2, count: int) -> void: torn.append(count)
	_player.tickets_torn.connect(note)
	_player.look = open
	_player.press_skill(0)
	_play(1.9)
	var first := _lost(foes[0])
	var is_waiting := torn.is_empty()
	foes[0].place(foes[0].ground + open * 20.0)
	_play(0.6)
	var total := _lost(foes[0])
	_check("當票 3 張黏在同一隻身上，先造成 120%", absf(first - 24.0) < 0.1, "%.1f" % first)
	# 引爆是 3 × 60% ×（1 + 2 × 10%）。
	var is_right := is_waiting and torn == [3] and absf(total - 67.2) < 0.1
	_check("黏上 2 秒後一起引爆，合計 336%", is_right, "%.1f，應為 67.2" % total)
	_check("引爆不會波及旁邊的敵人", _lost(foes[1]) == 0.0, "%.1f" % _lost(foes[1]))
	_reset()
	foes = _gather([open * 200.0])
	foes[0].place(_player.ground + open.rotated(deg_to_rad(-6.0)) * 190.0)
	torn.clear()
	_player.look = open
	_player.press_skill(0)
	_play(2.8)
	total = _lost(foes[0])
	var is_single := torn == [1] and absf(total - 20.0) < 0.1
	_check("只黏一張就沒有加成，合計 100%", is_single, "%.1f，%s" % [total, torn])
	_player.tickets_torn.disconnect(note)


## 沒丟中、敵人先倒下、敵人有護盾、途中受傷和閃避。
func _test_ticket_loose() -> void:
	var is_ticket := func(node: Node) -> bool: return node is TdTicket
	var torn := [0]
	var note := func(_at: Vector2, _count: int) -> void: torn[0] += 1
	_player.tickets_torn.connect(note)
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 60.0, open * 60.0 + open.orthogonal() * 90.0])
	_player.look = open
	_player.press_skill(0)
	_play(0.6)
	var had := _count_nodes(is_ticket)
	foes[0].receive(_big_hit(), open)
	_play(2.4)
	var is_gone: bool = had == 3 and torn[0] == 0 and _count_nodes(is_ticket) == 0
	_check("敵人先倒下，當票就消失，不會引爆", is_gone and _lost(foes[1]) == 0.0)
	_reset()
	_gather([])
	_player.look = open
	_player.press_skill(0)
	_play(0.9)
	_check("沒丟中的當票會消失", _count_nodes(is_ticket) == 0)
	_reset()
	foes = _gather([open * 60.0])
	_player.look = open
	_player.press_skill(0)
	_play(0.8)
	var hit := HitInfo.new()
	hit.amount = 5.0
	_player.receive(hit, open)
	var was_hurt := _player.state == TdPlayer.State.HURT
	_play(0.3)
	_player.press_dodge()
	_play(0.05)
	var was_dodging := _player.state == TdPlayer.State.DODGE
	_play(2.0)
	var is_kept: bool = was_hurt and was_dodging and torn[0] == 1
	_check("受傷和閃避都不會弄掉黏著的當票", is_kept and _lost(foes[0]) > 60.0)
	_reset()
	foes = _gather([open * 60.0])
	foes[0].give_shield(500.0)
	_player.look = open
	_player.press_skill(0)
	_play(2.8)
	var is_soaked := _lost(foes[0]) == 0.0 and absf(foes[0].shield - 432.8) < 0.1
	_check("當票引爆也由護盾先扛", is_soaked, "護盾剩 %.1f" % foes[0].shield)
	_player.tickets_torn.disconnect(note)


func _test_bell() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 40.0, open * 94.0])
	_player.target_point = foes[0].ground
	var start := foes[0].ground
	_player.press_skill(1)
	_play(0.3)
	for index: int in 30:
		foes[0]._tick_body(STEP)
	var first := _lost(foes[0])
	var pushed := (foes[0].ground - start).dot(open)
	_check("按鈴 90%，把敵人推開 1 格以上", absf(first - 18.0) < 0.1 and pushed > 32.0, "%.0f 像素" % pushed)
	# 人走開了，鈴留在原地響。
	foes[0].place(start)
	var bell_at := _player.ground
	_player.place(bell_at - open * 60.0)
	_play(0.5)
	var is_quiet := absf(_lost(foes[0]) - first) < 0.1
	_play(0.4)
	var is_echoed := is_quiet and absf(_lost(foes[0]) - 36.0) < 0.1
	_check("1 秒後在原地再響一次，又是 90%", is_echoed, "%.1f" % _lost(foes[0]))
	_play(0.5)
	var is_bell := func(node: Node) -> bool: return node is TdBell
	_check("圈外的敵人不受影響，鈴響完會收掉", _lost(foes[1]) == 0.0 and _count_nodes(is_bell) == 0)


func _test_stamp() -> void:
	_reset()
	var open := _open_direction()
	var foes := _gather([open * 90.0, open * 90.0 + open.orthogonal() * 58.0])
	_player.target_point = foes[0].ground
	_player.press_skill(2)
	_play(0.5)
	var is_early := _lost(foes[0]) > 0.0
	_play(0.14)
	var is_heavy := absf(_lost(foes[0]) - 40.0) < 0.1 and foes[0].state == TdEnemy.State.STAGGER
	_check("印章 0.5 秒後落地，200% 並打斷敵人", not is_early and is_heavy, "%.1f" % _lost(foes[0]))
	_play(0.5)
	var is_stamp := func(node: Node) -> bool: return node is TdStamp
	_check("圈外的敵人不受影響，印章會收走", _lost(foes[1]) == 0.0 and _count_nodes(is_stamp) == 0)
	_reset()
	_gather([])
	var spots: Array[Vector2] = []
	var note := func(at: Vector2, _reach: float) -> void: spots.append(at)
	_player.stamp_landed.connect(note)
	_player.target_point = _player.ground + open * 2000.0
	_player.press_skill(2)
	_play(0.8)
	_player.stamp_landed.disconnect(note)
	var gap := spots[0].distance_to(_player.ground) if spots.size() == 1 else -1.0
	_check("印章最遠 6 格，不會隔著房子蓋", gap >= 0.0 and gap <= 192.1 and
		_room.map.has_sight(_player.ground, spots[0]), "%.0f 像素" % gap)


## 三招都不能隔著房子打到人。
func _test_pawn_walls() -> void:
	var tried := 0
	var leaks: Array[int] = [0, 0, 0]
	for number: int in 5:
		_room.dream_index = number
		_room.build_now(number + 1)
		_hold()
		var foe := _gather([Vector2.ZERO])[0]
		var here := 0
		for y: int in range(1, _room.map.size.y - 1):
			for x: int in range(1, _room.map.size.x - 1):
				var way := Vector2i(1, 0) if (x + y) % 2 == 0 else Vector2i(0, 1)
				var near := Vector2i(x, y) - way
				var far := Vector2i(x, y) + way
				if here >= 4 or not (_room.map.is_walkable(near) and _room.map.is_walkable(far)):
					continue
				var at := TdMap.cell_center(near)
				var other := TdMap.cell_center(far) - Vector2(way) * 14.0
				if _room.map.has_sight(at, other):
					continue
				here += 1
				tried += 1
				for index: int in 3:
					foe.place(other)
					foe.health = foe.max_health
					_player.revive_at(at)
					_player.look = Vector2(way)
					_player.target_point = other
					_player.press_skill(index)
					_play(1.2)
					leaks[index] += 1 if _lost(foe) > 0.0 else 0
	_room.dream_index = 0
	_check("三招都不會穿過房子", tried >= 5 and leaks == [0, 0, 0], "%d 處，%s" % [tried, leaks])


## 夜班鞋的加成，第一下和第二下都要吃到。順便看地上的圈有沒有壓在預告下面。
func _test_pawn_stride() -> void:
	var open := _open_direction()
	var totals: Array[float] = []
	var is_below := true
	# 前三輪穿夜班鞋，後三輪換成在改造台強化過。
	for turn: int in 6:
		var index := turn % 3
		_reset()
		var foe := _gather([open * 40.0])[0]
		_player.look = open
		_player.target_point = foe.ground
		if turn < 3:
			_player.stride = 0.5
		else:
			_player.powers = {&"ticket": 1.5, &"bell": 1.5, &"stamp": 1.5}
		_player.press_skill(index)
		_play(0.3)
		for child: Node in _room.world.get_children():
			if child is TdBell or child is TdStamp:
				var ring := child.get_child(0) as Node2D
				is_below = is_below and (child as Node2D).z_index == 0 and ring.z_index == -2
		_play(2.5)
		totals.append(_lost(foe))
	var is_right := absf(totals[0] - 100.8) < 0.1 and absf(totals[1] - 54.0) < 0.1
	is_right = is_right and absf(totals[2] - 60.0) < 0.1
	var is_same := true
	for index: int in 3:
		is_same = is_same and absf(totals[index] - totals[index + 3]) < 0.1
	for name: String in ["chase", "teeth", "shadow", "whisper"]:
		var other := load("res://data/skills/%s.tres" % name) as SkillData
		var plain := Skill.new()
		plain.data = other.duplicate() as SkillData
		plain.data.crit_base = 0.0
		plain.owner = _player
		var weapon := _player.tuning.weapon_damage
		is_same = is_same and is_equal_approx(plain.make_hit().amount, weapon * other.power)
	_player.powers = {}
	_check("強化 50%，三招的每一下都吃得到，收押技能不變", is_same, str(totals.slice(3)))
	_check("夜班鞋加 50%，三招的每一下都吃得到", is_right, str(totals))
	_check("鈴和印章的地面圈壓在攻擊預告下面", is_below)


## 直接給數值，不管是哪個節點給的。
func _learn(stats: Dictionary[StringName, float]) -> TdEnemy:
	_reset()
	_player.talents = Talents.new()
	_player.talents._sums = stats
	var foe := _gather([_open_direction() * 40.0])[0]
	foe.max_health = 9999.0
	foe.health = foe.max_health
	return foe


## 打一下，回傳打掉多少。
func _tap(foe: TdEnemy, amount: float = 20.0) -> float:
	var before := foe.health
	var hit := HitInfo.new()
	hit.amount = amount
	_player.deal(foe, hit, Vector2.RIGHT, 0.0, 0.0)
	return before - foe.health


## 天賦：每種數值都真的有效果，沒點就沒有。
func _test_talents() -> void:
	var foe := _learn({})
	var is_plain := _tap(foe) == 20.0 and _tap(foe) == 20.0 and foe.panic_count() == 0
	is_plain = is_plain and foe.charm_ratio() == 0.0 and _player.weapon() == 20.0
	_learn({&"tough": 0.08, &"lucid": 0.5})
	var hit := HitInfo.new()
	hit.amount = 50.0
	_player.receive(hit, Vector2.RIGHT)
	var is_right := is_equal_approx(_player.health, _player.max_health - 46.0)
	_player.health = _player.max_health * 0.5
	is_right = is_right and is_equal_approx(_player.weapon(), 25.0)
	_player.heal(999.0)
	is_right = is_right and is_equal_approx(_player.health, _player.max_health * 0.7)
	_player.health = _player.max_health * 0.9
	_player.heal(10.0)
	is_right = is_right and is_equal_approx(_player.health, _player.max_health * 0.9)
	_check("天賦・清醒：少受傷、睡意低傷害高、恢復到七成為止", is_plain and is_right)
	_test_talent_crits()
	_test_talent_pace()
	_test_talent_numbers()
	_test_talent_fear()
	_test_talent_desire()
	_test_talent_limits()
	_player.talents = Talents.new()
	_reset()


## 爆擊率 50% 時，擲很多次。回傳爆擊幾次，-1 是傷害不對。
func _roll_many(plain: float, crit: float) -> int:
	var crits := 0
	for index: int in 4000:
		var hit := HitInfo.new()
		hit.amount = 100.0
		_player.talents.roll_crit(hit, 0.5, 1.5)
		crits += int(hit.is_crit)
		if not is_equal_approx(hit.amount, crit if hit.is_crit else plain):
			return -1
	return crits


func _test_talent_crits() -> void:
	_learn({&"crit_rate": 0.4, &"crit_damage": 0.25})
	var usual := _roll_many(100.0, 175.0)
	_learn({&"foretold": 1.0})
	var is_right := absi(usual - 2800) < 150 and absi(_roll_many(70.0, 250.0) - 2000) < 160
	_check("天賦・預知：爆擊更常、更痛，核心有代價", is_right, "%d 次" % usual)


func _test_talent_pace() -> void:
	var foe := _learn({&"cooldown": 0.08, &"repeat": 0.15, &"damage": 0.5})
	_player.press_skill(1)
	_player.tick(STEP)
	var wait := _player.skills[1].cooldown_left
	_player._last_hit.clear()
	var is_right := absf(wait - 4.6) < 0.02 and is_equal_approx(_tap(foe), 20.0)
	is_right = is_right and is_equal_approx(_tap(foe), 23.0)
	_player._clock += 3.1
	is_right = is_right and is_equal_approx(_tap(foe), 20.0)
	# 增加 50% 和增加 15% 是相加：20 乘 1.65，不是乘 1.5 再乘 1.15。
	var hit := HitInfo.new()
	hit.amount = 30.0
	hit.increased = 0.5
	_player.bless(foe, hit)
	is_right = is_right and is_equal_approx(hit.amount, 33.0)
	foe = _learn({&"endless": 0.4})
	is_right = is_right and is_equal_approx(_tap(foe), 14.0) and is_equal_approx(_tap(foe), 28.0)
	# 當票引爆也算重複打中：黏上 3 張 40%，引爆 3 張各 72%。
	var paper := _use("ticket", [])
	_player.talents._sums = {&"repeat": 1.0}
	var before := paper.health
	_player.revive_at(_player.ground)
	_player.press_skill(0)
	_play(4.0)
	is_right = is_right and absf(before - paper.health - (8.0 + 16.0 * 2 + 14.4 * 2 * 3)) < 0.1
	Kit.wear(_player, Kit.PAWN)
	_player.links = {}
	_check("天賦・重複：冷卻變短，3 秒內重複打更痛", is_right, "冷卻 %.2f" % wait)


## 能力、三種打法、出手速度、移動速度、閃避冷卻。
func _test_talent_numbers() -> void:
	_learn({&"brave": 10.0, &"damage": 0.1, &"melee": 0.2, &"spell": 0.3, &"ranged": 0.4})
	var gifts := _player.talents
	var is_right := is_equal_approx(gifts.sleep(), 20.0)
	is_right = is_right and is_equal_approx(gifts.increase(SkillData.Style.MELEE), 0.34)
	is_right = is_right and is_equal_approx(gifts.increase(SkillData.Style.SPELL), 0.44)
	is_right = is_right and is_equal_approx(gifts.increase(SkillData.Style.RANGED), 0.54)
	var bell := _player.skills[1].make_hit()
	var usual := 18.0 * 1.44 * (_player.tuning.crit_damage if bell.is_crit else 1.0)
	_check("天賦・能力和打法傷害：膽量、近戰、法術、遠攻", is_right and is_equal_approx(bell.amount, usual))
	var times: Array[int] = []
	for speed: float in [0.0, 0.25]:
		_learn({&"speed": speed})
		_player.press_attack()
		var steps := 0
		while steps < 200 and (_player.state == TdPlayer.State.ATTACK or steps < 2):
			_player.tick(STEP)
			steps += 1
		times.append(steps)
	_learn({&"move": 0.2, &"dodge": 0.5})
	_player.move_direction = _open_direction()
	var from := _player.ground
	for index: int in 30:
		_player.tick(STEP)
	var far := from.distance_to(_player.ground)
	_player.press_dodge()
	_player.tick(STEP)
	_player.move_direction = Vector2.ZERO
	is_right = absf(times[0] / float(times[1]) - 1.25) < 0.1 and far > 88.0 and far < 97.0
	is_right = is_right and absf(_player.dodge_cooldown_left - 0.6) < 0.02
	_check("天賦・出手、走路、閃避都變快", is_right, "%s，走 %.0f 像素" % [times, far])


func _test_talent_fear() -> void:
	var stats: Dictionary[StringName, float] = {
		&"fear": 0.15, &"fear_damage": 0.25, &"vicious": 0.6, &"fear_time": 1.0, &"vision": 10.0
	}
	var foe := _learn(stats)
	var scared := 0
	for index: int in 4000:
		var tap := HitInfo.new()
		_player.bless(foe, tap)
		scared += tap.panic
	var is_right := _roll_many(100.0, 0.0) == 0 and absi(scared - 600) < 110
	stats[&"fear"] = 1.0
	_tap(foe)
	var before := foe.health
	for index: int in 360:
		foe._tick_panic(STEP)
	# 20 的 12%，5 秒，增加 25% 加想像 5%，再更多 60%。
	var lost := before - foe.health
	var told := "%d 次，恐慌打掉 %.1f" % [scared, lost]
	_check("天賦・恐懼：會嚇到人，恐慌更痛更久，不再爆擊", is_right and absf(lost - 24.96) < 0.1, told)
	Kit.wear(_player, Kit.DREAM)
	# 一秒跳 4 次，每次分到四分之一的機率；給 4 才會每跳都中。
	stats[&"fear"] = 4.0
	stats[&"desire"] = 20.0
	var pool := TdPool.new()
	for skill: Skill in _player.skills + _player.spare:
		if skill is SkillShadow:
			pool.skill = skill
	foe = _gather([_open_direction() * 40.0])[0]
	foe.max_health = 9999.0
	foe.health = 9999.0
	pool.place_at(foe.ground, _room.map)
	_room.world.add_child(pool)
	for index: int in 60:
		pool.advance(STEP)
	_room.world.remove_child(pool)
	pool.queue_free()
	is_right = foe.panic_count() >= 5 and foe.charm_ratio() > 0.0
	told = "%d 層，著迷 %.2f" % [foe.panic_count(), foe.charm_ratio()]
	_check("黑影每跳也吃得到「任何攻擊」的天賦", is_right, told)
	Kit.wear(_player, Kit.PAWN)


func _test_talent_desire() -> void:
	var foe := _learn({&"desire": 20.0, &"desire_time": 1.0})
	_tap(foe, 80.0)
	var is_right := is_equal_approx(foe.charm_ratio(), 0.8) and not foe.is_charmed()
	_tap(foe)
	for index: int in 210:
		foe._tick_charm(STEP)
	is_right = is_right and foe.is_charmed()
	for index: int in 40:
		foe._tick_charm(STEP)
	_check("天賦・慾望：打人累積著迷，倒戈 4 秒", is_right and not foe.is_charmed())
	var gifts := Talents.new()
	gifts.learn([&"desire_0", &"desire_1", &"desire_2", &"desire_3", &"desire_4"])
	foe = _learn(gifts.totals())
	foe.max_health = 60.0
	foe.health = 60.0
	_tap(foe)
	_tap(foe)
	_check("走到中點，血少的敵人死掉前也會倒戈", foe.is_charmed(), "%.0f" % foe.health)


## 能力、上限、核心的代價，還有王和黑影也要照規則走。
func _test_talent_limits() -> void:
	var stats: Dictionary[StringName, float] = {
		&"calm": 10.0, &"cooldown": 0.9, &"tough": 0.9, &"vision": 20.0, &"desire": 20.0
	}
	var foe := _learn(stats)
	var gifts := _player.talents
	var is_right := is_equal_approx(gifts.speed(), 1.02) and is_equal_approx(gifts.cooldown(), 0.5)
	is_right = is_right and is_equal_approx(gifts.taken_damage(), 0.4)
	_tap(foe)
	# 20 點著迷，想像 20 點再多 10%。
	is_right = is_right and is_equal_approx(foe._charm, 22.0)
	foe = _learn({&"desire": 20.0, &"beloved": 1.0})
	is_right = is_right and is_equal_approx(_tap(foe), 14.0) and is_equal_approx(foe._charm, 28.0)
	_check("天賦・上限和萬人迷：最多少一半，著迷加倍、傷害少三成", is_right)
	var plain := _lost(_use("shadow", []))
	Kit.wear(_player, ["shadow"], [], false)
	foe = _gather([_open_direction() * 40.0])[0]
	_player.talents._sums = {&"foretold": 1.0}
	_player.target_point = foe.ground
	_player.revive_at(_player.ground)
	_player.press_skill(0)
	_play(5.0)
	var layer := foe.panic_layers()[0].x
	is_right = absf(_lost(foe) / plain - 0.7) < 0.01 and absf(layer - 10.0 * 0.7 * 0.12) < 0.01
	_check("黑影也要付核心的代價", is_right, "%.2f" % (_lost(foe) / plain))
	_learn({&"speed": 1.0})
	_player.move_direction = _open_direction()
	var from := _player.ground
	for index: int in 30:
		_player.tick(STEP)
	is_right = from.distance_to(_player.ground) < 82.0
	_player.press_dodge()
	_player.tick(STEP)
	is_right = is_right and absf(_player.state_time) < 0.02
	_player.tick(STEP)
	is_right = is_right and _player.state_time < 0.04
	_player.move_direction = Vector2.ZERO
	_learn({&"fear_time": 1.0})
	var pair := _gather([_open_direction() * 40.0, _open_direction() * 70.0])
	pair[0].add_panic(1, 20.0, 1.0)
	pair[0].stain(2.0)
	pair[0].hurt_quietly(99999.0)
	is_right = is_right and is_equal_approx(pair[1].panic_layers()[0].y, 5.0)
	_check("出手速度不影響走路和閃避，傳出去的恐慌也多 1 秒", is_right)
	_room.build_arena(3)
	_hold()
	var boss := _room.boss
	boss.state = TdEnemy.State.APPROACH
	var hit := HitInfo.new()
	hit.amount = 20.0
	hit.panic = 1
	hit.panic_power = 2.0
	hit.panic_extra = 1.0
	hit.fear = 0.4
	boss.receive(hit, Vector2.RIGHT)
	var layers := boss.panic_layers()
	is_right = layers.size() == 2 and layers[0].is_equal_approx(Vector2(4.8, 5.0))
	is_right = is_right and layers[1].is_equal_approx(Vector2(1.92, 5.0))
	boss.add_charm(100.0)
	is_right = is_right and boss.state == TdEnemy.State.SWOON
	for index: int in 100:
		boss._swoon(STEP, _player)
		boss.state_time += STEP
		if boss.state != TdEnemy.State.SWOON:
			break
	boss.add_charm(500.0)
	is_right = is_right and boss._charm == 0.0 and boss._calm_left > 9.0
	_check("王吃得到恐慌天賦，恍神完 10 秒內不再累積", is_right)


## 接上輔助，對著一隻不會倒的敵人用一次。
func _use(id: String, gems: Array[StringName]) -> TdEnemy:
	var way := _open_direction()
	var foe := _gather([way * 40.0])[0]
	_player.revive_at(_player.ground)
	_player.talents = Talents.new()
	# 不要爆擊，傷害才比得準。
	_player.talents._sums = {&"vicious": 0.00001}
	var links := SupportSet.new()
	for gem: StringName in gems:
		links.add(Links.find(gem))
	_player.links = {StringName(id): links}
	_player.target_point = foe.ground
	_player.look = way
	if id == "lantern":
		_player.press_attack()
	else:
		Kit.wear(_player, [id], [], false)
		_player.press_skill(0)
	_play(5.0)
	return foe


## 四顆輔助接在八招上，每一格都要真的有效果。
func _test_supports() -> void:
	_reset()
	var weak: Array[String] = []
	var told: Array[String] = []
	for id: String in [
		"lantern", "ticket", "bell", "stamp", "chase", "teeth", "shadow", "whisper", "alarm"
	]:
		var home := _player.ground
		var plain := _use(id, [])
		var usual := plain.max_health - plain.health
		var is_clean := plain.fuse == null
		var scared := plain.panic_count()
		var love := plain._charm + 1000.0 * float(plain.is_charmed())
		_player.place(home)
		var twice := _use(id, [&"again"])
		var ratio := (twice.max_health - twice.health) / usual
		told.append("%s %.2f" % [id, ratio])
		# 剛好兩次 65% 是 1.3；當票疊更多張、追擊疊更多恐慌，會再高一點。
		if ratio < 1.28 or ratio > 1.75:
			weak.append(id + " 連發")
		_player.place(home)
		var fear := _use(id, [&"fear"])
		# 本來就疊滿 10 層的，看每一層有沒有變強。
		if fear.panic_count() <= scared and scared < Damage.PANIC_MAX:
			weak.append(id + " 恐懼")
		_player.place(home)
		var lover := _use(id, [&"love"])
		if lover._charm + 1000.0 * float(lover.is_charmed()) <= love:
			weak.append(id + " 慾望")
		_player.place(home)
		if not is_clean or _use(id, [&"burst"]).fuse == null:
			weak.append(id + " 爆開")
		_player.place(home)
	_check("四顆輔助接在八招上都有效果", weak.is_empty(), "、".join(weak))
	_check("連發重放：兩次都是 65%", weak.is_empty(), "、".join(told))
	_test_support_numbers()
	_test_echo()
	_test_echo_strength()
	_test_blast()
	_test_blast_limits()
	_player.links = {}
	_player.talents = Talents.new()
	Kit.wear(_player, Kit.PAWN)
	_reset()


## 效果剛好是寫在資料裡的數字，輔助等級每級多兩成。
func _test_support_numbers() -> void:
	var told: Array[float] = []
	for level: float in [1.0, 1.2]:
		var links := SupportSet.new()
		links.scale = level
		for id: StringName in [&"fear", &"love", &"again"]:
			links.add(Links.find(id))
		var hit := HitInfo.new()
		hit.amount = 40.0
		links.put_on(hit, 20.0)
		told.append_array([hit.fear, hit.charm, links.power()])
	var love := Links.find(&"love").charm
	var hoped: Array[float] = [0.4, love * 2.0, 0.65, 0.48, love * 2.4, 1.0 - 0.35 / 1.2]
	var is_right := true
	for index: int in hoped.size():
		is_right = is_right and is_equal_approx(told[index], hoped[index])
	_check("輔助的數字和資料一樣，輔助等級每級多兩成", is_right, str(told))


## 補的那一下也吃得到夜班鞋，受傷就取消。
func _test_echo_strength() -> void:
	var foe := _use("lantern", [&"again"])
	_player.tuning = _player.tuning.duplicate() as PlayerTuning
	_player.revive_at(_player.ground)
	_player._combo_left = 0.0
	_player.stride = 0.6
	foe.health = foe.max_health
	_player.attack_held = true
	var falls: Array[float] = []
	var before := foe.health
	for index: int in 40:
		_player.tick(STEP)
		if foe.health < before:
			falls.append(before - foe.health)
			before = foe.health
	_player.attack_held = false
	var is_right: bool = falls.size() >= 2 and falls.count(falls[0]) == 2 and falls[0] > falls.min()
	_check("按住連打，補的那一下也吃得到夜班鞋", is_right, str(falls))
	_play(2.0)
	_player.revive_at(_player.ground)
	foe.health = foe.max_health
	_player.press_attack()
	while _player._echo_left <= 0.0:
		_player.tick(STEP)
	before = foe.health
	var hurt := HitInfo.new()
	hurt.amount = 5.0
	_player.receive(hurt, Vector2.RIGHT)
	_play(0.5)
	_check("補刀之前受傷，就沒有第二道", foe.health == before)


func _test_echo() -> void:
	_use("bell", [&"again"])
	Kit.wear(_player, Kit.PAWN)
	_player.links = {&"bell": SupportSet.new()}
	_player.links[&"bell"].add(Links.find(&"again"))
	_player.revive_at(_player.ground)
	var is_bell := func(node: Node) -> bool: return node is TdBell
	_play(3.0)
	_player.press_skill(1)
	_player.tick(STEP)
	var wait := _player.skill_wait_left()
	_play(0.3)
	var cooling := _player.skills[1].cooldown_left
	_play(0.25)
	var is_right := _count_nodes(is_bell) == 2 and wait > 0.5 and cooling > 4.5
	is_right = is_right and _player.state == TdPlayer.State.FREE
	_check("連發重放：自動再放一次，冷卻只算一次", is_right, "%d 個鈴" % _count_nodes(is_bell))
	_play(3.0)
	_player.revive_at(_player.ground)
	_player.press_skill(1)
	_play(0.12)
	var hurt := HitInfo.new()
	hurt.amount = 5.0
	_player.receive(hurt, Vector2.RIGHT)
	_play(0.5)
	is_right = _count_nodes(is_bell) == 1 and _player.skills[1].cooldown_left > 3.5
	_check("連發重放：被打斷就沒有第二次，冷卻照算", is_right)


## 倒下爆開：會傳下去、隔一段時間就不算、恐慌打倒的也算。
func _test_blast() -> void:
	_player.links = {}
	var way := _open_direction()
	var foes := _gather([way * 40.0, way * 95.0, way * 150.0])
	for foe: TdEnemy in foes:
		foe.max_health = 60.0
		foe.health = 60.0
	foes[1].health = 20.0
	foes[0].light_fuse(Links.find(&"burst"))
	foes[0].hurt_quietly(60.0)
	_play(0.1)
	var is_right := foes[1].health == 20.0
	_play(0.4)
	is_right = is_right and not foes[1].is_alive() and is_equal_approx(foes[2].health, 36.0)
	_check("倒下爆開：炸到的倒下會接著炸", is_right, "最後一隻剩 %.0f" % foes[2].health)
	var late := _gather([way * 40.0, way * 80.0])
	late[0].light_fuse(Links.find(&"burst"))
	for index: int in 250:
		late[0].tick(STEP)
	late[0].hurt_quietly(99999.0)
	_play(0.4)
	_check("倒下爆開：隔超過 4 秒就不會炸", late[1].health == late[1].max_health)
	var shut := _gather([way * 40.0, way * 80.0])
	shut[0].light_fuse(Links.find(&"burst"))
	shut[0].hurt_quietly(99999.0)
	_room._drop_casts()
	_play(0.4)
	_check("離開或倒下時，還沒炸的就收掉", shut[1].health == shut[1].max_health)


## 炸不到太遠的和牆後面的，補打會重新算 4 秒。
func _test_blast_limits() -> void:
	var way := _open_direction()
	var reach := Links.find(&"burst").burst_radius * TdMap.TILE
	var foes := _gather([way * 20.0, way * (20.0 + reach - 4.0), way * (24.0 + reach + 12.0)])
	foes[0].light_fuse(Links.find(&"burst"))
	for index: int in 150:
		foes[0].tick(STEP)
	foes[0].light_fuse(Links.find(&"burst"))
	for index: int in 150:
		foes[0].tick(STEP)
	foes[0].place(_player.ground + way * 20.0)
	foes[0].hurt_quietly(99999.0)
	_play(0.4)
	var is_right := foes[1].health < foes[1].max_health and foes[2].health == foes[2].max_health
	_check("倒下爆開：補打重新算 4 秒，太遠的炸不到", is_right)
	var pair: Array[Vector2] = []
	for number: int in range(1, 21):
		_room.build_now(number)
		_hold()
		pair = _split_pair(reach)
		if pair[0] != pair[1]:
			break
	var split := _gather([pair[0] - _player.ground, pair[1] - _player.ground])
	split[0].light_fuse(Links.find(&"burst"))
	split[0].hurt_quietly(99999.0)
	_play(0.4)
	is_right = pair[0] != pair[1] and split[1].health == split[1].max_health
	_check("倒下爆開：隔著牆炸不到", is_right, "%.0f 像素" % pair[0].distance_to(pair[1]))


## 找兩個站得住、離得近、中間卻被擋住的位置。
func _split_pair(most: float) -> Array[Vector2]:
	var size := _room.map.size
	for index: int in size.x * size.y:
		var near := Vector2i(index % size.x, floori(index / float(size.x)))
		for step: Vector2i in [Vector2i(2, 0), Vector2i(0, 2), Vector2i(1, 1)]:
			var from := TdMap.cell_center(near)
			var to := TdMap.cell_center(near + step)
			if from.distance_to(to) > most or not _room.map.fits(from, 9.0):
				continue
			if _room.map.fits(to, 9.0) and not _room.map.has_sight(from, to):
				return [from, to]
	return [Vector2.ZERO, Vector2.ZERO]


## 弱的擊退不能吃掉強的；主角倒下時，放出去的東西要收掉。
func _test_pawn_clash() -> void:
	_reset()
	var open := _open_direction()
	var foe := _gather([open * 40.0])[0]
	var start := foe.ground
	_player.press_skill(1)
	_play(0.12)
	var tap := HitInfo.new()
	tap.knockback = 10.0
	foe.receive(tap, open)
	for index: int in 30:
		foe._tick_body(STEP)
	var pushed := (foe.ground - start).dot(open)
	_reset()
	foe = _gather([open * 40.0])[0]
	_player.look = open
	_player.press_skill(0)
	_play(0.6)
	var had := _lost(foe)
	_player.receive(_big_hit(), open)
	_play(2.4)
	var is_dropped := had > 0.0 and not _player.is_alive() and is_equal_approx(_lost(foe), had)
	_check("鈴的擊退不會被弱的擊退吃掉", pushed > 32.0, "%.0f 像素" % pushed)
	_check("主角倒下後，黏著的當票不會再引爆", is_dropped)
	_reset()


## 起手時間、停頓次數，走進門時三種東西都要收掉。
func _test_pawn_feel() -> void:
	var slowest := 0
	for number: int in 3:
		_reset()
		_gather([_open_direction() * 90.0])
		_player.press_skill(number)
		var ticks := 0
		while (not _player.skills[number].released or ticks == 0) and ticks < 60:
			_player.tick(STEP)
			ticks += 1
		slowest = maxi(slowest, ticks)
	_check("三招按下到放出都不超過 0.1 秒", slowest <= 6, "%d 格" % slowest)
	_reset()
	Feel.reset()
	var open := _open_direction()
	var foes := _gather([open * 40.0])
	_player.look = open
	_player.press_skill(0)
	var stops := 0
	var was_frozen := false
	_play(2.0)
	for index: int in 60:
		_play(STEP)
		Feel.advance(STEP)
		if Feel.is_frozen() and not was_frozen:
			stops += 1
		was_frozen = Feel.is_frozen()
	_check("三張一起引爆只停頓一下", stops == 1 and _lost(foes[0]) > 60.0, "%d 下" % stops)
	_reset()
	Feel.reset()
	foes = _gather([open * 60.0])
	_player.look = open
	_player.target_point = foes[0].ground
	for number: int in 3:
		_player.press_skill(number)
		_play(0.46)
	var is_ours := func(node: Node) -> bool:
		return node is TdTicket or node is TdBell or node is TdStamp
	var had := _count_nodes(is_ours)
	_room.exit_marker.is_open = true
	_player.place(_room.exit_marker.ground)
	_room.advance(STEP)
	await get_tree().process_frame
	await get_tree().process_frame
	var is_clean := _room.finished and _count_nodes(is_ours) == 0 and _count_effects() == 0
	_check("走進門時，當票、鈴、印章都會收掉", had == 5 and is_clean, "本來有 %d 個" % had)
	Kit.wear(_player, Kit.DREAM, Kit.DREAM_SPARE)
	_reset()
	await get_tree().process_frame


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
	_check(
		"4 種共用怪、這張地圖的怪和守門的都會出現，開頭只有最簡單的",
		seen.size() == 6 and is_easy, str(seen),
	)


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
		# 一組只有十輪左右，碰巧中兩下就會誤報，所以用三組固定的亂數合起來算。
		for turn: int in 3:
			var boss := _enter_arena(int(option) + 1)
			boss._rng.seed = int(option) * 10 + turn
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
func _test_boss_fight(title: String, most: float) -> void:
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
		is_fair = is_fair and clock > 35.0 and clock < most and hurts <= 12
	_player.attack_held = false
	_check(title, is_fair, "；".join(times))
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
	# 還在放招時換不掉，直接重裝，後面的檢查才不會拿錯技能。
	Kit.wear(_player, Kit.DREAM, Kit.DREAM_SPARE)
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


## 用真的時間跑，燈泡全中時停頓不能太久。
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
	Kit.wear(_player, ["teeth", "whisper", "chase"])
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


## 三招基礎技能，各拍第一下和第二下。最後一欄是跑幾格畫面。
func _shoot_pawn() -> void:
	Kit.wear(_player, Kit.PAWN)
	var spread: Array[Vector2] = [
		Vector2(66, 10), Vector2(52, 52), Vector2(8, 72), Vector2(96, 60), Vector2(60, 98)
	]
	for moment: Array in [
		["s6_ticket_fly", 0, 0.18, 3], ["s6_ticket_stuck", 0, 1.4, 3], ["s6_ticket_tear", 0, 2.27, 6],
		["s7_bell", 1, 0.12, 8], ["s7_bell_wait", 1, 0.8, 3], ["s7_bell_echo", 1, 1.1, 7],
		["s8_stamp_shadow", 2, 0.36, 3], ["s8_stamp_drop", 2, 0.5, 3], ["s8_stamp_land", 2, 0.6, 6],
	]:
		_reset()
		Feel.reset()
		_room.map.reveal(_player.ground)
		_gather(spread)
		_player.look = Vector2(1, 1).normalized()
		_player.target_point = _player.ground + Vector2(56, 56)
		_player.press_skill(moment[1])
		_play(moment[2])
		for index: int in int(moment[3]):
			await get_tree().process_frame
		for enemy: TdEnemy in _room.enemies():
			enemy._animate()
		Feel.freeze(3.0)
		await _shot(moment[0])
	Feel.reset()
	Kit.wear(_player, Kit.DREAM, Kit.DREAM_SPARE)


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
	await _shoot_pawn()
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
