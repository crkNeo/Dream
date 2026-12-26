class_name FxCheck
extends RefCounted
## 特效的規矩：會自己消失、不蓋住預告、不用紅色、不洩漏誰是真的。由 topdown_runner 帶著跑。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const Kit := preload("res://tests/kit.gd")
const EVERY: Array[StringName] = [
	&"ticket", &"bell", &"stamp", &"alarm", &"bus", &"teeth", &"shadow", &"chase", &"whisper",
	&"draw", &"crash"
]

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room
	hero = host._player


func all() -> void:
	_check_colors()
	_check_squash()
	await _check_engine()
	await _check_split()
	Kit.wear(hero, Kit.DREAM, Kit.DREAM_SPARE)
	room.dream_index = 0
	run._reset()


## 紅色只留給敵人的攻擊預告。
func _check_colors() -> void:
	var worst := ""
	var sets: Array[Array] = [
		TdEffects.HOT, TdEffects.ASH, TdEffects.INK, TdLoveEffects.PETAL,
		TdCastEffects.BRAND, TdCastEffects.MINT, TdCastEffects.COLD, TdCastEffects.CLAW,
		TdStepEffects.BOXES, TdStepEffects.YELLOW, TdStepEffects.NAMES,
		TdStepEffects.DAWN, TdStepEffects.PLAIN, TdStepEffects.GOLD,
	]
	sets.append_array(TdCastEffects.PAINT.values())
	for colors: Array in sets:
		for color: Color in colors:
			# 夠亮、而且紅得沒有黃也沒有紫。
			if color.r > 0.5 and maxf(color.g, color.b) < color.r * 0.55:
				worst = str(color)
	run._check("特效的顏色裡沒有紅色", worst == "", worst)


## 壓扁只動畫面，會彈回原狀，體型和位置都不變。
func _check_squash() -> void:
	run._reset()
	var foe := run._gather([Vector2(40, 0)])[0]
	var wide := foe.radius
	foe.squash(Vector2(0.2, -0.2))
	foe.shine(Color.WHITE)
	var is_flat := foe.figure.scale.x > 1.1
	for index: int in 40:
		foe._tick_body(RunnerScript.STEP)
	var is_back := foe.figure.scale == Vector2.ONE and foe.radius == wide
	run._check("壓扁會彈回來，不動體型", is_flat and is_back)


## 讓引擎自己跑：每一招都放一次，加上閃避、受傷、撿東西和王倒下，最後一個都不能留。
func _check_engine() -> void:
	run._reset()
	Feel.reset()
	var fx := room.effects
	var most := 0
	hero.set_physics_process(true)
	for id: StringName in EVERY:
		run._gather([Vector2(48, 10), Vector2(38, 44)])
		Kit.wear(hero, [String(id)])
		hero.health = hero.max_health
		hero.target_point = hero.ground + Vector2(46, 46)
		hero.skill_gap_left = 0.0
		hero.press_skill(0)
		await run.get_tree().create_timer(0.35).timeout
		most = maxi(most, run._count_effects())
	hero.set_physics_process(false)
	var at := hero.ground
	fx.cast.swing(hero, hero.tuning.combo[2], 1.0)
	fx.cast.forget()
	fx.cast.impact(at, Vector2.RIGHT, true)
	fx.cast._on_slipped()
	fx.cast._gain(at, Color.ORANGE, 3)
	fx.pawn.turn_bus(at, Vector2.RIGHT)
	fx.pawn.blast(at, 60.0)
	fx.vanish(at, 9.0, 40.0)
	most = maxi(most, run._count_effects())
	var is_under := true
	for node: Node in run.get_tree().get_nodes_in_group(TdEffects.GROUP):
		if node is TdBurst or node is TdStain or node is TdCharge or node is TdMark \
				or node is TdCrack:
			is_under = is_under and (node as Node2D).z_index <= -2
		elif node is TdSpray:
			var spray := node as TdSpray
			is_under = is_under and spray.z_index + spray._floor.z_index <= -2
	run._check("衝擊波、痕跡和落地的碎片都在預告下面", is_under)
	for index: int in 60 * 12:
		await run.get_tree().physics_frame
		if run._count_effects() == 0 and fx._sparks.is_empty():
			break
	var left := run._count_effects() + fx._sparks.size()
	run._check("每一招的特效都會自己消失", most > 20 and left == 0, "最多 %d，剩 %d" % [most, left])


## 混在分身裡走位的時候，本尊腳邊不能冒出任何東西。
func _check_split() -> void:
	room.dream_index = RunnerScript.DREAMS.find("notes")
	var stranger := run._enter_arena(5) as TdBossStranger
	stranger._enter(TdEnemy.State.APPROACH)
	hero.place(stranger.ground + Vector2(50, 40))
	stranger.is_enraged = true
	stranger.shine(Color.WHITE)
	stranger.squash(Vector2(0.2, -0.2))
	stranger._begin(TdBoss.Move.SPLIT)
	stranger.set_physics_process(true)
	var tree := run.get_tree()
	var known: Dictionary[Node, bool] = {}
	var is_even := stranger.figure.scale == Vector2.ONE
	var watched := 0
	var given_away := ""
	for index: int in 60 * 6:
		await tree.physics_frame
		hero.heal(100.0)
		# 只看走位的時候。衝過來時每個人都從自己的線上揚起一樣的東西。
		if not stranger.is_mixed() or stranger._step != TdBossStranger.Step.WALK:
			break
		if stranger.doubles.is_empty():
			continue
		watched += 1
		var mine := (stranger.figure.material as ShaderMaterial).get_shader_parameter(&"shine") as Vector3
		is_even = is_even and mine.length() < 0.01
		for double: TdDouble in stranger.doubles:
			var other := double.figure.material as ShaderMaterial
			is_even = is_even and (other.get_shader_parameter(&"shine") as Vector3).length() < 0.01
			is_even = is_even and double.figure.scale == stranger.figure.scale
		for node: Node in tree.get_nodes_in_group(TdEffects.GROUP):
			if known.has(node):
				continue
			known[node] = true
			var gap := TdMap.to_ground((node as Node2D).position).distance_to(stranger.ground)
			if watched > 1 and gap < 30.0:
				given_away = node.get_script().get_global_name()
	stranger.set_physics_process(false)
	run._check("分身和本尊看起來一樣，特效不會說出誰是真的",
		is_even and watched > 30 and given_away == "", "%d 格 %s" % [watched, given_away])
