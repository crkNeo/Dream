class_name LegendCheck
extends KingCheck
## 主線傳奇新的五種規則：大衣的影子、近處的手電筒、閃避後的黃傘、慢慢扣的外套、昨天的你。


func all() -> void:
	room.dream_index = 0
	_check_near()
	_check_cover()
	_check_bear()
	_check_shade()
	_check_again()
	await _check_ghost_leaves()
	hero.talents = Talents.new()
	run._reset()


## 穿上真的那一件，數值照 data/gear.tres。
func _wear(id: StringName) -> TdEnemy:
	run._reset()
	Kit.wear(hero, Kit.PAWN, [], false)
	hero.talents = Talents.new().with(Gear.find_base(id).stats)
	hero.harm = 1.0
	hero.look = run._open_direction()
	var foe := run._only_enemy(hero.ground + hero.look * 40.0)
	foe.max_health = 9999.0
	foe.health = 9999.0
	return foe


func _hurt(amount: float, way: Vector2) -> bool:
	hero._invulnerable_left = 0.0
	var hit := HitInfo.new()
	hit.amount = amount
	return hero.receive(hit, way)


func _check_near() -> void:
	var foe := _wear(&"milk_tooth_gift")
	var found: Array[float] = []
	for gap: float in [40.0, 160.0]:
		foe.ground = hero.ground + hero.look * gap
		var hit := HitInfo.new()
		hit.amount = 100.0
		hero.bless(foe, hit)
		found.append_array([hit.amount, hit.amount * hit.panic_power])
	var is_right := is_equal_approx(found[0], 112.0) and is_equal_approx(found[2], 88.0)
	is_right = is_right and is_equal_approx(found[1], found[3])
	run._check("送的手電筒：兩格內多 12%，更遠少 12%，恐慌不變", is_right, str(found))


func _check_cover() -> void:
	_wear(&"umbrella_gift")
	run._clear_enemies()
	var is_right := _hurt(5.0, -hero.look)
	hero._enter(TdPlayer.State.FREE)
	hero.press_dodge()
	run._play(0.5)
	is_right = is_right and hero.keepsake.open_left > 2.0 and hero.keepsake._umbrella.visible
	# 背後打不擋，傘還撐著。
	is_right = is_right and _hurt(5.0, hero.look) and hero.keepsake.open_left > 2.0
	is_right = is_right and not _hurt(5.0, -hero.look) and hero.keepsake.open_left == 0.0
	is_right = is_right and hero.is_invulnerable() and _hurt(5.0, -hero.look)
	run._play(1.0)
	hero.press_dodge()
	run._play(0.5)
	is_right = is_right and hero.keepsake.open_left == 0.0
	run._play(8.0)
	hero.press_dodge()
	run._play(0.5)
	is_right = is_right and hero.keepsake.open_left > 0.0
	run._play(3.0)
	is_right = is_right and hero.keepsake.open_left == 0.0 and not hero.keepsake._umbrella.visible
	run._check("送的黃傘：閃避後擋正面一下，背後不擋，8 秒一次", is_right)
	# 真的預告圈：圓心在背後也擋得住；直線從背後來就不擋。
	var lost: Array[float] = []
	for shape: TdHazard.Shape in [TdHazard.Shape.CIRCLE, TdHazard.Shape.LANE]:
		hero.keepsake.open_left = 2.0
		hero._invulnerable_left = 0.0
		hero.health = hero.max_health
		var hazard := TdHazard.new()
		hazard.shape = shape
		hazard.ground = hero.ground - hero.look * 20.0
		hazard.aim = hero.look
		hazard.windup = 0.05
		room.world.add_child(hazard)
		hazard.advance(0.1)
		lost.append(hero.max_health - hero.health)
	run._check("黃傘擋得住腳下的圓圈", lost[0] == 0.0 and lost[1] > 0.0, str(lost))


func _check_bear() -> void:
	var foe := _wear(&"coat_gift")
	var full := hero.health
	var far := foe.ground
	foe.ground = hero.ground + hero.look * 400.0
	_hurt(40.0, Vector2.RIGHT)
	var lost: Array[float] = [full - hero.health]
	run._play(2.0)
	lost.append(full - hero.health)
	run._play(2.5)
	lost.append(full - hero.health)
	# 挨一樣的一下，這次一直揮打。
	hero.health = full
	_hurt(40.0, Vector2.RIGHT)
	foe.place(far)
	hero.attack_held = true
	for index: int in 9:
		foe.place(hero.ground + hero.look * 40.0)
		run._play(0.5)
	hero.attack_held = false
	lost.append(full - hero.health)
	var is_right := is_equal_approx(lost[0], 20.0) and absf(lost[1] - 30.0) < 1.0
	is_right = is_right and absf(lost[2] - 40.0) < 0.1 and lost[3] < 33.0 and lost[3] > 20.0
	hero.health = 12.0
	_hurt(20.0, Vector2.RIGHT)
	run._play(5.0)
	is_right = is_right and hero.is_alive() and is_equal_approx(hero.health, 1.0)
	_hurt(40.0, Vector2.RIGHT)
	is_right = is_right and not hero.is_alive()
	run._check("送的外套：一半慢慢扣，揮打打中少扣，慢慢扣的不會驚醒", is_right, str(lost))


func _check_shade() -> void:
	_wear(&"night_shoes_found")
	run._clear_enemies()
	var is_right := _hurt(5.0, Vector2.RIGHT) and not hero.keepsake.is_shade_near()
	hero.health = hero.max_health * 0.25
	run._play(0.3)
	is_right = is_right and hero.keepsake._coat != null and hero.keepsake._coat.modulate.a > 0.5
	is_right = is_right and not _hurt(200.0, Vector2.RIGHT) and hero.is_alive()
	is_right = is_right and _hurt(5.0, Vector2.RIGHT)
	run._play(29.0)
	is_right = is_right and not hero.keepsake.is_shade_near()
	run._play(1.5)
	is_right = is_right and hero.keepsake.is_shade_near() and not _hurt(200.0, Vector2.RIGHT)
	run._check("撿到的夜班鞋：快醒時影子擋一次，30 秒後才再來", is_right)


func _check_again() -> void:
	var foe := _wear(&"uncut_found")
	hero.powers = {}
	hero.tuning.crit_base = 0.0
	var amounts: Array[float] = []
	var note := func(_to: TdActor, hit: HitInfo, _push: Vector2) -> void: amounts.append(hit.amount)
	hero.attack_landed.connect(note)
	var stood := hero.ground
	for index: int in 4:
		foe.place(hero.ground + hero.look * 40.0)
		hero.press_attack()
		run._play(1.2)
	hero.attack_landed.disconnect(note)
	# 第 4 下是第一段的力道，影子再補六成。
	var is_right := amounts.size() == 5 and is_equal_approx(amounts[4], amounts[3] * 0.6)
	is_right = is_right and hero.keepsake.swings == 0
	# 補那一下的時候，倒下的敵人看到的主角要在原位，揮完人也沒有移動。
	stood = hero.ground
	var seen: Array[Vector2] = []
	foe.place(hero.ground + hero.look * 40.0)
	foe.health = 1.0
	foe.defeated.connect(func() -> void: seen.append(hero.ground))
	hero._strike_again(0, hero.look, 0.0, stood + hero.look.orthogonal() * 24.0, 0.6)
	is_right = is_right and hero.ground == stood and seen == ([stood] as Array[Vector2])
	is_right = is_right and not is_instance_valid(hero.keepsake._ghost)
	run._check("撿到的車票：每第 4 次揮打，昨天的你補六成", is_right, str(amounts))


## 引擎自己跑：影子站出來、揮完要自己消失。
func _check_ghost_leaves() -> void:
	var foe := _wear(&"uncut_found")
	foe.place(hero.ground + hero.look * 40.0)
	hero.keepsake.swings = Damage.AGAIN_EVERY - 1
	hero.scripted = true
	hero.press_attack()
	hero.set_physics_process(true)
	var was_seen := false
	for index: int in 90:
		await run.get_tree().physics_frame
		var ghost := hero.keepsake._ghost
		was_seen = was_seen or (is_instance_valid(ghost) and ghost.visible)
	hero.set_physics_process(false)
	var is_right := was_seen and not is_instance_valid(hero.keepsake._ghost)
	run._check("昨天的你揮完自己消失", is_right)
