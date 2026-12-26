class_name YesterdayCheck
extends KingCheck
## 第五晚 Walt：開不完的末班車、王「昨天的自己」、公車折返、沒剪過的車票。


func all() -> void:
	room.dream_index = RunnerScript.DREAMS.find("bus")
	await _check_round_trip()
	_check_bus_skill()
	_check_uncut()
	var walt: Dictionary[TdBoss.Move, String] = {
		TdBoss.Move.ECHO: "重做一遍", TdBoss.Move.BUS: "末班車",
		TdBoss.Move.BELL: "按鈴", TdBoss.Move.SWEEP: "橫掃",
	}
	_check_moves("Walt", walt)
	_check_echo()
	_check_wall()
	_check_slip()
	_check_bell()
	_check_older()
	await _check_alive()
	walt.erase(TdBoss.Move.SWEEP)
	walt[TdBoss.Move.TWICE] = "前天的你也來了"
	_check_dodge("Walt", walt)
	run._test_boss_fight("機器人打得倒昨天的自己", 120.0)
	room.dream_index = 0
	run._reset()


# ---- 地圖 ----


func _check_round_trip() -> void:
	var is_right := true
	var spots: Array[Vector2i] = []
	for map_seed: int in range(1, 13):
		room.build_now(map_seed)
		is_right = is_right and room.loop != null
		if room.loop == null:
			break
		var cell := TdMap.cell_of(room.loop.bench)
		spots.append(cell)
		room.map.update_distance(TdMap.cell_center(room.map.start_cell))
		var whole := room.map.distance_at(room.map.exit_cell)
		var near := 9999
		for side: Vector2i in DreamLayout.SIDES:
			var far := room.map.distance_at(cell + side)
			if far >= 0:
				near = mini(near, far)
		is_right = is_right and near > whole * 0.2 and near < whole * 0.9
	run._check("不一樣的長椅都在半路上，走得到", is_right, str(spots))
	room.build_now(71)
	run._hold()
	var before: Array[Vector2] = []
	for enemy: TdEnemy in room.enemies():
		if enemy != room.guard:
			before.append(enemy.ground)
	# 打倒過的第二圈不會再掉東西，其他的照樣會掉。
	var fallen: TdEnemy = room.enemies()[0]
	fallen.health = 0.0
	fallen._enter(TdEnemy.State.DEAD)
	hero.health = 41.0
	room.exit_marker.is_open = true
	hero.place(room.exit_marker.ground)
	await room._leave()
	var after: Array[Vector2] = []
	for enemy: TdEnemy in room.enemies():
		enemy.set_physics_process(false)
		after.append(enemy.ground)
	is_right = room.loop.lap == 2 and not room.finished and not room.exit_marker.is_open
	is_right = is_right and hero.ground == TdMap.cell_center(room.map.start_cell)
	is_right = is_right and before == after and is_equal_approx(hero.health, 41.0)
	var full := room.enemies().filter(
		func(enemy: TdEnemy) -> bool: return enemy.has_meta(&"drop")
	)
	is_right = is_right and full.size() == after.size() - 1 and room.enemies()[0] not in full
	run._check("第一次走進門會回到起點，同一群敵人站在原地", is_right, "%d 隻會掉" % full.size())
	is_right = "長椅" in room.goal_text() and room.loop.visible
	hero.place(room.loop.bench + Vector2(200, 0))
	room.loop.advance(STEP)
	is_right = is_right and not room.loop.has_ticket
	hero.place(room.loop.bench + Vector2(34, 0))
	room.loop.advance(STEP)
	is_right = is_right and room.loop.has_ticket and room.exit_marker.is_open
	hero.place(room.exit_marker.ground)
	await room._leave()
	run._check("拿到沒剪過的票，門才通往外面", is_right and room.finished)
	hero.heal(100.0)


# ---- 技能和傳奇 ----


func _check_bus_skill() -> void:
	run._reset()
	Kit.wear(hero, ["bus"])
	var open: Vector2 = run._open_direction()
	var foes: Array[TdEnemy] = run._gather([open * 60.0, open * 90.0])
	for foe: TdEnemy in foes:
		foe.max_health = 9999.0
		foe.health = 9999.0
	hero.look = open
	hero.press_skill(0)
	run._play(0.4)
	var once := foes.map(func(foe: TdEnemy) -> float: return 9999.0 - foe.health)
	run._play(1.4)
	var twice := foes.map(func(foe: TdEnemy) -> float: return 9999.0 - foe.health)
	var is_right := true
	for index: int in foes.size():
		is_right = is_right and once[index] > 0.0 and twice[index] > once[index] * 1.4
	var is_bus := func(node: Node) -> bool: return node is TdRideBus
	is_right = is_right and run._count_nodes(is_bus) == 0
	run._check("公車折返來回各撞一次，開完會消失", is_right, "%s、%s" % [once, twice])
	var ends: Array[float] = []
	for is_branded: bool in [false, true]:
		run._reset()
		Kit.wear(hero, ["bus"])
		hero.branded.assign([&"bus"] if is_branded else [])
		var foe: TdEnemy = run._gather([open * 120.0])[0]
		foe.max_health = 9999.0
		foe.health = 9999.0
		hero.look = open
		hero.press_skill(0)
		run._play(1.8)
		ends.append(foe.ground.distance_to(hero.ground))
	hero.branded.clear()
	run._check(
		"烙印的「末班車」回程帶著敵人走", ends[1] < ends[0] - 40.0, "%.0f、%.0f" % [ends[0], ends[1]]
	)


func _check_uncut() -> void:
	run._reset()
	Kit.wear(hero, Kit.DREAM, Kit.DREAM_SPARE)
	var kept := hero.talents
	hero.talents = Talents.new().with({&"turn_back": 5.0} as Dictionary[StringName, float])
	room.job.is_punched = false
	var start := hero.ground
	run._play(1.0)
	var way: Vector2 = run._open_direction()
	hero.move_direction = way
	run._play(5.0)
	hero.move_direction = Vector2.ZERO
	var far := hero.ground.distance_to(start)
	_knock_out()
	room.advance(STEP)
	var is_right := hero.is_alive() and hero.health >= hero.max_health * 0.4
	is_right = is_right and hero.ground.distance_to(start) < far * 0.5 and hero.is_invulnerable()
	hero._invulnerable_left = 0.0
	_knock_out()
	room.advance(STEP)
	is_right = is_right and not hero.is_alive() and room.job.is_punched
	run._check("沒剪過的車票讓人回到 5 秒前，一張單只有一次", is_right, "走了 %.0f" % far)
	# 5 秒前站的那格被箱子佔住。
	run._reset()
	room.job.is_punched = false
	run._play(1.0)
	hero.move_direction = way
	run._play(5.0)
	hero.move_direction = Vector2.ZERO
	var cell := TdMap.cell_of(hero.tape.ago(5.0).ground)
	room.map.block(cell, true)
	_knock_out()
	room.advance(STEP)
	is_right = hero.is_alive() and room.map.fits(hero.ground, 9.0)
	run._check("5 秒前站的地方被佔住，就放在旁邊站得下的地方", is_right)
	hero.talents = kept
	room.job.is_punched = false
	run._reset()


func _knock_out() -> void:
	var hit := HitInfo.new()
	hit.amount = 9999.0
	hero.receive(hit, Vector2.RIGHT)


# ---- 昨天的自己 ----


## 主角先走一段、揮一下，再換王照做。
func _walk_and_swing() -> Array[Vector2]:
	_enter()
	hero.place(room.map.center + Vector2(-60, 60))
	hero.tape.clear()
	var path: Array[Vector2] = [hero.ground]
	hero.look = Vector2.RIGHT
	hero.move_direction = Vector2.RIGHT
	run._play(1.0)
	hero.move_direction = Vector2.ZERO
	hero.press_attack()
	run._play(0.8)
	path.append(hero.ground)
	hero.move_direction = Vector2.UP
	run._play(1.2)
	hero.move_direction = Vector2.ZERO
	path.append(hero.ground)
	return path


func _check_echo() -> void:
	var path := _walk_and_swing()
	king._begin(TdBoss.Move.ECHO)
	_tick()
	var is_right := king.ground.distance_to(path[0]) < 24.0
	var fans: Array[Vector2] = []
	for child: Node in room.world.get_children():
		var hazard := child as TdHazard
		if hazard != null and hazard.shape == TdHazard.Shape.SECTOR:
			fans.append(hazard.ground)
	var has_swing := fans.any(func(at: Vector2) -> bool: return at.distance_to(path[1]) < 30.0)
	is_right = is_right and has_swing and fans[-1].distance_to(path[2]) < 24.0
	var nearest := INF
	for index: int in 240:
		_tick()
		if king.move == TdBoss.Move.ECHO:
			nearest = minf(nearest, king.ground.distance_to(path[1]))
	is_right = is_right and nearest < 24.0 and king.move != TdBoss.Move.ECHO
	run._check("牠照著主角剛走的路重走，在主角揮過的地方揮", is_right, "%d 下" % fans.size())
	is_right = king.sheet == hero.sheet
	is_right = is_right and king.figure.self_modulate.b > king.figure.self_modulate.r + 0.2
	run._check("牠就是主角的樣子，顏色是冷的", is_right)


## 主角貼著牆走過的路，牠也要走得完。
func _check_wall() -> void:
	var worst := 0.0
	for turn: int in 8:
		_enter(turn + 1)
		hero.place(room.map.center + Vector2(0, 60))
		hero.tape.clear()
		var way := Vector2.from_angle(TAU * turn / 8.0)
		hero.move_direction = way
		run._play(3.5)
		hero.move_direction = way.orthogonal()
		run._play(1.5)
		hero.move_direction = Vector2.ZERO
		var goal := hero.ground
		king._begin(TdBoss.Move.ECHO)
		var last := king.ground
		for index: int in 300:
			_tick()
			if king.move != TdBoss.Move.ECHO:
				break
			last = king.ground
		worst = maxf(worst, last.distance_to(goal))
	run._check("主角貼著牆走過的路，牠也走得完", worst < 12.0, "最多差 %.0f" % worst)


func _check_slip() -> void:
	_enter()
	hero.place(room.map.center)
	hero.tape.clear()
	run._play(0.8)
	var hit := HitInfo.new()
	hit.amount = 5.0
	hero.receive(hit, Vector2.RIGHT)
	run._play(1.6)
	hero.heal(100.0)
	king._weak_clock = 0.0
	(king as TdBossYesterday)._since_slip = 99.0
	king._begin(TdBoss.Move.ECHO)
	var has_fallen := false
	for index: int in 200:
		_tick()
		has_fallen = has_fallen or king.move == TdBoss.Move.TRIP
	run._check("重做到主角受傷的那一刻，牠也跌倒", has_fallen)


func _check_bell() -> void:
	var path := _walk_and_swing()
	hero.health = 37.0
	var before := hero.ground
	king._begin(TdBoss.Move.BELL)
	var span := (king as TdBossYesterday)._yesterday().bell_wait
	_tick(span - 0.1)
	var is_right := hero.ground == before
	_tick(0.2)
	is_right = is_right and hero.ground.distance_to(path[0]) < 24.0
	is_right = is_right and is_equal_approx(hero.health, 37.0)
	run._check("按鈴退回 3 秒前的位置，體力不變", is_right)
	hero.heal(100.0)


func _check_older() -> void:
	_walk_and_swing()
	run._play(4.0)
	var yesterday := king as TdBossYesterday
	yesterday.is_enraged = true
	king._begin(TdBoss.Move.TWICE)
	_tick(0.5)
	var is_shade := func(node: Node) -> bool: return node is TdEcho.Shade
	var is_right := yesterday.older != null and run._count_nodes(is_shade) >= 1
	is_right = is_right and room.enemies().size() == 1
	for index: int in 60 * 6:
		_tick()
		if king.move != TdBoss.Move.TWICE:
			break
	is_right = is_right and yesterday.older == null and king.move != TdBoss.Move.TWICE
	run._check("半血後前天的自己也來重做，做完就不見", is_right)


## 讓引擎自己跑，公車、影子、倒退的箭頭都會自己收掉。
func _check_alive() -> void:
	_enter()
	hero.place(room.map.center + Vector2(80, 0))
	king.set_physics_process(true)
	hero.set_physics_process(true)
	king.is_enraged = true
	var is_right := true
	var most := 0
	var is_bus := func(node: Node) -> bool: return node is TdBus
	for move: TdBoss.Move in [TdBoss.Move.BUS, TdBoss.Move.BELL, TdBoss.Move.TWICE]:
		king._begin(move)
		for index: int in 60 * 6:
			king._weak_clock = 0.0
			await run.get_tree().physics_frame
			hero.heal(100.0)
			most = maxi(most, run._count_nodes(is_bus))
			if king.move != move:
				break
		is_right = is_right and king.move != move
	king.set_physics_process(false)
	hero.set_physics_process(false)
	for index: int in 60:
		await run.get_tree().physics_frame
	var left := run._count_nodes(func(node: Node) -> bool:
		return node is TdBus or node is TdEcho.Target or node is TdHazard)
	run._check("讓引擎自己跑，每招都會結束、東西都收掉", is_right and left == 0 and most >= 1,
		"公車 %d 輛、剩 %d" % [most, left])
	# 按鈴按到一半倒下。
	king._begin(TdBoss.Move.BELL)
	_tick(0.3)
	king.set_physics_process(true)
	var hit := HitInfo.new()
	hit.amount = 99999.0
	king.receive(hit, Vector2.RIGHT)
	await run.get_tree().physics_frame
	await run.get_tree().physics_frame
	left = run._count_nodes(func(node: Node) -> bool: return node is TdEcho.Target)
	for index: int in 60 * 6:
		if not is_instance_valid(king):
			break
		await run.get_tree().physics_frame
	left += run._count_nodes(func(node: Node) -> bool: return node is TdEcho.Shade)
	run._check("牠倒下時，倒退的記號和身後的影子都會收掉", left == 0 and not is_instance_valid(king),
		"剩 %d" % left)
