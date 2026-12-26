class_name AimCheck
extends RefCounted
## 自動鎖敵和輕微修正：該幫的幫，不該幫的不幫，也不洩漏王在哪裡。由 topdown_runner 帶著跑。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const Kit := preload("res://tests/kit.gd")
const STEP := 1.0 / 60.0

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer
var open := Vector2.RIGHT


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room
	hero = host._player


func all() -> void:
	Kit.wear(hero, Kit.PAWN, [], false)
	_check_swing()
	_check_reach()
	_check_back()
	_check_line()
	_check_stamp()
	_check_free()
	_check_secret()
	_check_behind()
	_check_danger()
	_check_stick()
	await _check_mouse()
	room.dream_index = 0
	run._reset()


func _start(offsets: Array[Vector2]) -> Array[TdEnemy]:
	run._reset()
	hero.has_aim_help = true
	hero.move_direction = Vector2.ZERO
	open = run._open_direction()
	var turned: Array[Vector2] = []
	for offset: Vector2 in offsets:
		turned.append(open * offset.x + open.orthogonal() * offset.y)
	return run._gather(turned)


## 游標放在地上哪裡，方向也跟著換。
func _point(at: Vector2) -> void:
	hero.target_point = at
	hero.look = (at - hero.ground).normalized()


func _swing() -> void:
	hero.press_attack()
	for index: int in 24:
		hero.tick(STEP)
		Feel.reset()


func _check_swing() -> void:
	# 游標偏了 80 度也打得到，在背後的不會打。
	var foes := _start([Vector2(6, 44)])
	_point(hero.ground + open * 90.0)
	_swing()
	var is_right := foes[0].health < foes[0].max_health
	foes = _start([Vector2(-44, 0)])
	_point(hero.ground + open * 90.0)
	_swing()
	is_right = is_right and foes[0].health == foes[0].max_health and hero.aim.dot(open) > 0.99
	run._check("揮打會轉向游標那一側的敵人，不會打背後的", is_right)
	# 兩隻都在旁邊時，游標指著誰就打誰，就算另一隻比較近。
	foes = _start([Vector2(24, -24), Vector2(34, 30)])
	_point(foes[1].ground)
	var is_picked := AimHelp.swing(hero, hero.tuning.combo[0]) == foes[1]
	_point(hero.ground + open * 120.0 - open.orthogonal() * 20.0)
	is_picked = is_picked and AimHelp.swing(hero, hero.tuning.combo[0]) == foes[0]
	run._check("游標指著的優先，沒指著才挑最近的", is_picked)


## 差一點打不到會多跨一步；太遠的不會衝過去；往後退時不會被拉回去。
func _check_reach() -> void:
	var step := hero.tuning.combo[0]
	var foes := _start([Vector2(80, 0)])
	hero.place(foes[0].ground - open * (step.reach + step.lunge + foes[0].radius + 10.0))
	_point(foes[0].ground)
	_swing()
	var is_right := foes[0].health < foes[0].max_health
	foes = _start([Vector2(80, 0)])
	hero.place(foes[0].ground - open * (step.reach + step.lunge + foes[0].radius + 10.0))
	_point(foes[0].ground)
	hero.move_direction = -open
	is_right = is_right and AimHelp.step_in(hero, foes[0], step) == 0.0
	hero.place(foes[0].ground - open * (step.reach + step.lunge + foes[0].radius + 30.0))
	is_right = is_right and AimHelp.swing(hero, step) == null
	run._check("差一點會多跨半步，太遠不會衝過去", is_right)


## 關掉幫忙時和以前完全一樣；叛徒不會被鎖。
func _check_back() -> void:
	var foes := _start([Vector2(6, 44)])
	hero.has_aim_help = false
	_point(hero.ground + open * 90.0)
	hero.press_attack()
	hero.tick(STEP)
	var is_right := hero.aim.dot(open) > 0.99
	foes = _start([Vector2(6, 44)])
	foes[0].add_charm(999.0)
	_point(hero.ground + open * 90.0)
	is_right = is_right and foes[0].is_charmed()
	is_right = is_right and AimHelp.swing(hero, hero.tuning.combo[0]) == null
	run._check("不會自動去打正在幫忙的敵人", is_right)


## 丟東西只在指著身體時修正，指著頭也算；指著旁邊的空地就照游標，抓提前量不會被改掉。
func _check_line() -> void:
	var foes := _start([Vector2(90, 0)])
	var to := (foes[0].ground - hero.ground).normalized()
	_point(foes[0].ground + open.orthogonal() * 34.0)
	var is_right := AimHelp.line(hero, 200.0).is_equal_approx(hero.look)
	is_right = is_right and not hero.look.is_equal_approx(to)
	_point(foes[0].ground)
	is_right = is_right and AimHelp.line(hero, 40.0).is_equal_approx(hero.look)
	_point(TdMap.to_ground(foes[0].position - Vector2(0, foes[0].tall - 2.0)))
	is_right = is_right and AimHelp.line(hero, 200.0).is_equal_approx(to)
	hero.press_skill(0)
	hero.tick(STEP)
	is_right = is_right and hero.aim.is_equal_approx(to)
	run._check("丟東西指著身體才幫忙，指旁邊照游標", is_right)


## 指著敵人的頭，印章也會砸在他腳下；指著空地就砸空地。
func _check_stamp() -> void:
	var foes := _start([Vector2(90, 0)])
	var stamp := hero.skills[2]
	hero.target_point = TdMap.to_ground(foes[0].position - Vector2(0, foes[0].tall - 2.0))
	var is_right := stamp._aimed_spot().distance_to(foes[0].ground) < 1.0
	var empty := hero.ground + open.orthogonal() * 60.0
	hero.target_point = empty
	is_right = is_right and stamp._wanted_spot() == empty
	stamp.is_triggered = true
	hero.target_point = TdMap.to_ground(foes[0].position - Vector2(0, foes[0].tall - 2.0))
	is_right = is_right and stamp._wanted_spot() == hero.target_point
	stamp.is_triggered = false
	run._check("印章砸在指著的敵人腳下，指空地就砸空地", is_right)


## 黑影要能放在敵人會經過的地方，完全照游標。
func _check_free() -> void:
	Kit.wear(hero, Kit.DREAM, [], false)
	var foes := _start([Vector2(90, 0)])
	hero.target_point = foes[0].ground + open * 9.0
	var is_right := hero.skills[1] is SkillShadow
	is_right = is_right and hero.skills[1]._wanted_spot() == hero.target_point
	run._check("黑影完全照游標放", is_right)
	Kit.wear(hero, Kit.PAWN, [], false)


## 自動鎖敵不能說出答案：分身時真的和假的對調，鎖到的位置不變；躲進門裡的王鎖不到。
func _check_secret() -> void:
	room.dream_index = RunnerScript.DREAMS.find("notes")
	var is_right := true
	var locked := 0
	var king := run._enter_arena(5)
	king._enter(TdEnemy.State.APPROACH)
	hero.has_aim_help = true
	hero.place(king.ground + Vector2(50, 40))
	king._begin(TdBoss.Move.SPLIT)
	var stranger := king as TdBossStranger
	var middle := stranger._center
	for turn: int in 48:
		for gap: float in [0.0, 50.0, 80.0]:
			hero.place(middle + Vector2.from_angle(TAU * turn / 48.0) * gap)
			_point(hero.ground + Vector2.from_angle(TAU * turn / 48.0 + gap) * 100.0)
			var before := _answers()
			var double := stranger.doubles[turn % stranger.doubles.size()]
			var spot := double.ground
			double.place(king.ground)
			king.place(spot)
			is_right = is_right and before == _answers()
			locked += 0 if AimHelp.swing(hero, hero.tuning.combo[0]) == null else 1
	run._check("真假分身對調，鎖到的位置一樣", is_right and locked > 10, "鎖到 %d 次" % locked)
	room.dream_index = RunnerScript.DREAMS.find("doors")
	var returns := run._enter_arena(5) as TdBossReturns
	returns._enter(TdEnemy.State.APPROACH)
	hero.has_aim_help = true
	returns._go_in(returns.doors[0])
	returns._animate()
	hero.place(returns.ground + Vector2(40, 0))
	_point(returns.ground)
	is_right = not returns.visible and AimHelp.under_cursor(hero, 220.0) == null
	is_right = is_right and AimHelp.swing(hero, hero.tuning.combo[0]) == null
	hero.move_direction = Vector2.ZERO
	hero.look = Vector2.UP
	hero.aim_with_pad(Vector2.ZERO)
	is_right = is_right and hero.target_point.distance_to(returns.ground) > 1.0
	run._check("王躲在門裡，鎖不到也瞄不到", is_right)


## 高大的王站在主角前面，身體會蓋到主角另一側。那一側有小怪時，要打小怪。
func _check_behind() -> void:
	var foes := _start([])
	var near := room.spawn_enemy(hero.ground + Vector2(40, 40), TdEnemy.Kind.GUARD)
	var small := room.spawn_enemy(hero.ground + Vector2(-30, -30), TdEnemy.Kind.SHADE)
	for foe: TdEnemy in [near, small]:
		foe.set_physics_process(false)
	near.tall = 112.0
	_point(TdMap.to_ground(small.position + Vector2(6, -20)))
	var step := hero.tuning.combo[0]
	var is_right := foes.is_empty() and AimHelp._is_on(TdMap.to_screen(hero.target_point), near)
	is_right = is_right and AimHelp.swing(hero, step) == small
	is_right = is_right and AimHelp.spot(hero, 200.0) == small.ground
	is_right = is_right and AimHelp.line(hero, 200.0).dot(hero.look) > 0.9
	# 前後疊在一起，算畫在前面的。
	small.place(near.ground - Vector2(12, 12))
	_point(TdMap.to_ground(near.position + Vector2(0, -20)))
	is_right = is_right and AimHelp._is_on(TdMap.to_screen(hero.target_point), small)
	is_right = is_right and AimHelp.under_cursor(hero, 200.0) == near
	run._check("不會轉到反方向去打，重疊時算前面那個", is_right)


## 跨半步不能把人送進紅色裡。
func _check_danger() -> void:
	var step := hero.tuning.combo[0]
	var foes := _start([Vector2(80, 0)])
	hero.place(foes[0].ground - open * (step.reach + step.lunge + foes[0].radius + 10.0))
	var is_right := AimHelp.step_in(hero, foes[0], step) > 0.0
	foes[0].strike_reach = 63.0
	foes[0]._enter(TdEnemy.State.WINDUP)
	is_right = is_right and foes[0].is_warning() and AimHelp.step_in(hero, foes[0], step) == 0.0
	foes[0]._enter(TdEnemy.State.APPROACH)
	var hazard := TdHazard.new()
	hazard.shape = TdHazard.Shape.CIRCLE
	hazard.ground = foes[0].ground
	hazard.reach = 60.0
	room.world.add_child(hazard)
	is_right = is_right and AimHelp.step_in(hero, foes[0], step) == 0.0
	hazard.free()
	run._check("跨半步不會跨進紅色裡", is_right)


## 推著右搖桿時，揮打和技能都不能離開推的方向。
func _check_stick() -> void:
	var worst := 1.0
	for turn: int in 12:
		# 兩隻差 35 度，近的那隻不能把方向再拉走一次。
		var way := Vector2.from_angle(TAU * turn / 12.0)
		var foes := _start([way * 56.0, way.rotated(deg_to_rad(35.0)) * 34.0])
		foes[0].tall = 112.0
		for push: int in 24:
			var stick := Vector2.from_angle(TAU * push / 24.0)
			hero.aim_with_pad(stick)
			hero.has_aim_help = true
			hero._start_attack(0)
			worst = minf(worst, hero.aim.dot(stick))
			worst = minf(worst, AimHelp.line(hero, 200.0).dot(stick))
	hero.is_stick_aiming = false
	run._reset()
	run._check("推右搖桿時不會被拉走", worst >= AimHelp.STICK_FACING - 0.01, "最偏 %.2f" % worst)


## 真的按滑鼠、讓引擎自己跑：鎖定要真的有打開。
func _check_mouse() -> void:
	_start([])
	hero.has_aim_help = false
	hero.scripted = false
	hero.using_pad = false
	hero.set_physics_process(true)
	await run.get_tree().physics_frame
	await run.get_tree().physics_frame
	var way := hero.look.rotated(deg_to_rad(65.0))
	if not room.map.has_sight(hero.ground, hero.ground + way * 44.0):
		way = hero.look.rotated(deg_to_rad(-65.0))
	var foe := run._put(way * 44.0, TdEnemy.Kind.SHADE)
	Input.action_press("skill_1")
	for index: int in 4:
		await run.get_tree().physics_frame
	Input.action_release("skill_1")
	var is_right := hero.has_aim_help and hero.state == TdPlayer.State.ATTACK
	is_right = is_right and hero.aim.dot((foe.ground - hero.ground).normalized()) > 0.95
	hero.set_physics_process(false)
	hero.scripted = true
	hero.attack_held = false
	run._check("真的按滑鼠也會鎖", is_right, "偏 %.2f" % hero.aim.dot(way))


func _answers() -> Array[Vector2]:
	var target := AimHelp.swing(hero, hero.tuning.combo[0])
	var pointed := AimHelp.under_cursor(hero, 220.0)
	return [
		Vector2.INF if target == null else target.ground,
		Vector2.INF if pointed == null else pointed.ground,
		AimHelp.line(hero, 220.0), AimHelp.spot(hero, 220.0),
	]
