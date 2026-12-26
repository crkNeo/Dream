class_name ReturnsCheck
extends RefCounted
## Paul 的王「來退貨的人」。由 topdown_runner 帶著跑，借它的房間。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const BossBot := preload("res://scripts/topdown/td_bot.gd")
const STEP := 1.0 / 60.0
const MOVES: Array[TdBoss.Move] = [
	TdBoss.Move.VISIT, TdBoss.Move.THROW, TdBoss.Move.SWEEP, TdBoss.Move.DOORS
]
const NAMES: Array[String] = ["登門", "退貨箱", "關門", "所有的門"]

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer
var king: TdBossReturns


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room
	hero = host._player


func all() -> void:
	room.dream_index = RunnerScript.DREAMS.find("doors")
	_check_place()
	_check_moves()
	_check_parcels()
	_check_doors()
	_check_wall()
	_check_cut()
	_check_chase()
	_check_dodge()
	run._test_boss_fight("機器人打得倒來退貨的人", 120.0)
	room.dream_index = 0
	run._reset()


func _enter(map_seed := 5) -> void:
	king = run._enter_arena(map_seed) as TdBossReturns
	king._enter(TdEnemy.State.APPROACH)


func _tick() -> void:
	king.tick(STEP)
	run._advance_hazards()


func _can_reach(cell: Vector2i) -> bool:
	room.map.update_distance(hero.ground)
	return room.map.distance_at(cell) >= 0


func _check_place() -> void:
	var least := 99
	var is_open := true
	for map_seed: int in range(1, 25):
		_enter(map_seed)
		least = mini(least, king.doors.size())
		is_open = is_open and _can_reach(TdMap.cell_of(king.ground)) and _can_reach(room.map.exit_cell)
		for door: TdDoor in king.doors:
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				is_open = is_open and _can_reach(TdMap.cell_of(door.ground + way * TdMap.TILE))
	run._check("Paul 的王：場上至少 4 扇門，都不會擋路", least >= 4 and is_open, "最少 %d 扇" % least)


## 站著不動讓牠打：每招都會出、都打得到，不會走出場地。
func _check_moves() -> void:
	_enter()
	king._rng.seed = 4
	var used: Dictionary[int, int] = {}
	var hurts: Dictionary[int, int] = {}
	king.move_changed.connect(func(next: TdBoss.Move) -> void: used[next] = used.get(next, 0) + 1)
	var is_right := true
	for index: int in 60 * 100:
		if index == 60 * 50:
			is_right = is_right and not used.has(TdBoss.Move.DOORS)
			king.health = king.max_health * 0.5
			king.hurt_quietly(1.0)
		var before := hero.health
		hero.tick(STEP)
		_tick()
		if hero.health < before:
			hurts[king.move] = hurts.get(king.move, 0) + 1
		hero.heal(100.0)
		Feel.reset()
		if not king.is_inside:
			is_right = is_right and room.map.fits(king.ground, 9.0)
		if index % 600 == 0:
			room.effects.clear()
	var all_used := true
	for option: TdBoss.Move in MOVES:
		all_used = all_used and used.get(option, 0) >= 2 and hurts.get(option, 0) >= 1
	run._check("Paul 的王：4 招都會用，也都會中", all_used, "用了 %s，打中 %s" % [used, hurts])
	run._check("Paul 的王：不會走出場地，半血才開所有的門", is_right)


## 場地中間附近一格四周都空的。
func _free_cell(way: Vector2) -> Vector2i:
	for gap: int in range(80, 200, 8):
		var cell := TdMap.cell_of(king.ground + way * gap)
		if king._is_roomy(cell):
			return cell
	return Vector2i(-1, -1)


func _drop_box(cell: Vector2i) -> void:
	var hazard := king._hazard(TdHazard.Shape.CIRCLE, TdMap.cell_center(cell), 10.0, 0.0)
	var box := TdParcel.create(king.ground, hazard, room)
	room.world.add_child(box)
	king._land(box, cell)
	king._clear_hazards()


## 躲在箱子後面：牠撞上去，箱子壞掉，牠愣住。沒躲正、斜著衝過來也一樣。
func _check_parcels() -> void:
	var crashed := 0
	var tried := 0
	for turn: int in 8:
		for side: float in [-20.0, 0.0, 20.0]:
			_enter()
			var way := Vector2.from_angle(TAU * turn / 8.0)
			var cell := _free_cell(way)
			if cell.x < 0:
				continue
			_drop_box(cell)
			var at := TdMap.cell_center(cell)
			hero.place(at + way * 44.0)
			king.place(at - way * 90.0 + way.orthogonal() * side)
			king._begin(TdBoss.Move.VISIT)
			king._to(TdBossReturns.Step.OUT)
			king.aim = way
			king._run_left = king._clear_run(king.ground, way)
			var health := hero.health
			for index: int in 60:
				if king._run_left > 0.0:
					king.tick(STEP)
			tried += 1
			if king.parcels.is_empty() and king._pause >= 1.0 and hero.health == health:
				crashed += 1 if room.map.fits(at, 9.0) else 0
	run._check(
		"躲在退貨箱後面，牠會撞上去愣住", tried >= 18 and crashed == tried,
		"%d 次撞上 %d 次" % [tried, crashed]
	)
	# 砸在人身上就壞掉，不會把人卡在箱子裡。同一格沒有人的話，箱子會留下。
	_enter()
	var spot := _free_cell(Vector2.RIGHT)
	hero.place(TdMap.cell_center(spot))
	_drop_box(spot)
	var is_right := king.parcels.is_empty() and room.map.fits(hero.ground, 9.0)
	hero.place(TdMap.cell_center(spot) + Vector2(0, 80))
	_drop_box(spot)
	is_right = is_right and king.parcels.size() == 1
	run._check("退貨箱砸在人身上會直接壞掉", is_right)


## 所有的門一起開：只有一扇沒有紅線，站到那條線以外就沒事。
func _check_doors() -> void:
	var is_right := true
	for turn: int in 12:
		_enter(turn + 1)
		king._rng.seed = turn
		king.is_enraged = true
		hero.place(king.ground + Vector2(40, 30))
		king._begin(TdBoss.Move.DOORS)
		var waited := 0
		while king._hazards.is_empty() and waited < 240:
			waited += 1
			_tick()
		var lanes := king._hazards.size()
		is_right = is_right and king.is_inside and lanes == king.doors.size() - 1
		is_right = is_right and king.ground == king._door.ground
		for lane: TdHazard in king._hazards:
			is_right = is_right and lane.covers(hero.ground, hero.radius)
			is_right = is_right and lane.ground.distance_to(king._door.ground) > 60.0
	run._check("所有的門一起開，只有一扇沒有紅線", is_right)


## 每 12 秒開錯一次門：撞牆跌倒，露出破綻。
func _check_wall() -> void:
	_enter()
	king._weak_clock = 99.0
	king._stalk_for = 0.0
	var waited := 0
	while not king.is_weak() and waited < 300:
		waited += 1
		_tick()
	var walls := king.doors.filter(func(door: TdDoor) -> bool: return door.part == "wall")
	var is_right := king.is_weak() and walls.size() == 1 and not king.is_inside
	while king.move != TdBoss.Move.STALK and waited < 900:
		waited += 1
		_tick()
	walls = king.doors.filter(func(door: TdDoor) -> bool: return door.part != "shut")
	run._check("開錯門會撞牆跌倒，站起來門就關上", is_right and walls.is_empty())


## 牠在門裡時，貼背追擊照樣閃得過去。
func _check_chase() -> void:
	RunnerScript.Kit.wear(hero, RunnerScript.Kit.DREAM, RunnerScript.Kit.DREAM_SPARE)
	_enter()
	king._go_in(king.doors[0])
	hero.place(_front(king.doors[0], 90.0))
	var index := 0
	for number: int in hero.skills.size():
		if hero.skills[number] is SkillChase:
			index = number
	var health := king.health
	var from := hero.ground
	hero.press_skill(index)
	run._play(0.5)
	var moved := hero.ground.distance_to(from)
	run._check(
		"牠在門裡，貼背追擊也閃得過去", moved > 40.0 and king.health < health,
		"移動 %.0f" % moved
	)


func _front(door: TdDoor, gap: float) -> Vector2:
	for turn: int in 16:
		var spot := door.ground + Vector2.from_angle(TAU * turn / 16.0) * gap
		if room.map.fits(spot, 9.0) and room.map.has_sight(spot, door.ground):
			return spot
	return door.ground


## 躲在門裡時恍神或被打倒，都要從門裡出來；倒下後箱子全部清掉。
func _check_cut() -> void:
	var is_right := true
	for is_kill: bool in [false, true]:
		_enter()
		var spot := _free_cell(Vector2.RIGHT)
		_drop_box(spot)
		is_right = is_right and king.parcels.size() == 1
		king._begin(TdBoss.Move.VISIT)
		var waited := 0
		while not king.is_inside and waited < 200:
			waited += 1
			_tick()
		is_right = is_right and king.is_inside
		if is_kill:
			king.receive(run._big_hit(), Vector2.RIGHT)
			is_right = is_right and king.state == TdEnemy.State.DEAD and king.parcels.is_empty()
			is_right = is_right and room.map.fits(TdMap.cell_center(spot), 9.0)
			var front := king.ground - king._door.ground
			is_right = is_right and front.x + front.y > 0.0
			is_right = is_right and room.exit_marker.is_open
		else:
			king.add_charm(100.0)
			is_right = is_right and king.state == TdEnemy.State.SWOON
		is_right = is_right and not king.is_inside and king._hazards.is_empty()
		is_right = is_right and room.map.fits(king.ground, 9.0)
	run._check("在門裡恍神或倒下，會從門裡出來", is_right)


## 邊躲邊量，箱子才會落在地上：站著不動的話，每一箱都砸在人身上壞掉。
func _check_dodge() -> void:
	var is_free := true
	var most := 0
	for number: int in MOVES.size():
		var hurts := 0
		var rounds := 0
		for turn: int in 3:
			_enter(turn + 1)
			king._rng.seed = number * 10 + turn
			king.is_enraged = true
			var bot := BossBot.new(room)
			bot.is_pacifist = true
			for index: int in 60 * 45:
				king._weak_clock = 0.0
				if king.move == TdBoss.Move.STALK and king.move_time > 0.8:
					king._begin(MOVES[number])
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
				most = maxi(most, king.parcels.size())
				if index % 60 == 0:
					is_free = is_free and room.map.fits(hero.ground, 9.0)
					is_free = is_free and _can_reach(room.map.exit_cell)
		run._check(
			"Paul 的王半血後的「%s」躲得掉" % NAMES[number],
			hurts <= rounds / 5, "%d 輪中 %d 下" % [rounds, hurts]
		)
	run._check("退貨箱最多 4 箱，不會把人關住", is_free and most == 4, "最多 %d 箱" % most)
