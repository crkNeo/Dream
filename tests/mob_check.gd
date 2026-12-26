class_name MobCheck
extends RefCounted
## 每張地圖自己的怪，十種。每種看兩件事：牠的把戲成立、躲得掉。由 topdown_runner 帶著跑，借它的房間。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const STEP := 1.0 / 60.0
## 哪張地圖有誰，圖上除了共用的五個動作還要有什麼。
const HOMES: Dictionary[String, String] = {
	"chased": "signal", "hospital": "gurney", "doors": "parcel", "notes": "slips",
	"office": "copier", "bus": "rider", "flower": "bud", "lotto": "ball", "poles": "bird",
	"road": "eyes",
}
const MORE_ACTIONS: Dictionary[String, String] = {
	"gurney": "tilt", "parcel": "shut", "slips": "cling", "ball": "blink", "bird": "fall",
}
const MARKED: Array[String] = ["bird", "eyes"]

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer
## 這一場的正中間，四面都是空地。
var home := Vector2.ZERO


## 記下引擎報的錯，讓引擎自己跑的那幾秒才知道有沒有事。
class ErrorLog:
	extends Logger
	var found: Array[String] = []

	func _log_error(
		_function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]
	) -> void:
		found.append("%s:%d %s %s" % [file.get_file(), line, code, rationale])


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room
	hero = host._player


func all() -> void:
	_check_sheets()
	_check_signal()
	_check_slam()
	_check_gurney()
	_check_parcel()
	_check_slips()
	_check_copier()
	_check_rider()
	_check_bud()
	_check_ball()
	_check_bird()
	_check_eyes()
	_check_drag()
	_check_numbers()
	_check_charm()
	_check_alone()
	_check_paths()
	await _check_engine()
	room.dream_index = 0
	run._reset()


## 借王的場地當空地，王先請出去。
func _enter(mob: String) -> void:
	room.dream_index = RunnerScript.DREAMS.find(HOMES.find_key(mob))
	home = run._enter_arena(3).ground
	run._clear_enemies()
	room.boss = null
	_stand(home)


func _stand(at: Vector2) -> void:
	hero.revive_at(at)
	hero.move_direction = Vector2.ZERO
	hero.attack_held = false
	hero.look = Vector2.RIGHT
	hero.aim = Vector2.RIGHT


func _put(offset: Vector2, kind := TdEnemy.Kind.LOCAL) -> TdEnemy:
	var foe := room.spawn_enemy(home + offset, kind)
	foe.set_physics_process(false)
	return foe


func _wake(offset: Vector2, kind := TdEnemy.Kind.LOCAL) -> TdEnemy:
	var foe := _put(offset, kind)
	foe._enter(TdEnemy.State.APPROACH)
	return foe


## 所有的怪、主角、丟出去的東西一起往前。
func _tick(seconds := STEP) -> void:
	for index: int in roundi(seconds / STEP):
		run._play(STEP)
		room.map.update_distance(hero.ground)
		for foe: TdEnemy in room.enemies():
			if not foe.is_queued_for_deletion():
				foe.tick(STEP)
		Feel.reset()


## 一直走到那個條件成立，回傳等了多久。等不到就是 -1。
func _until(is_done: Callable, most := 8.0) -> float:
	var waited := 0.0
	while waited < most:
		if is_done.call():
			return waited
		_tick()
		waited += STEP
	return -1.0


func _until_state(foe: TdEnemy, state: TdEnemy.State, most := 8.0) -> float:
	return _until(func() -> bool: return foe.state == state, most)


func _hit(amount: float, staggers := false) -> HitInfo:
	var hit := HitInfo.new()
	hit.amount = amount
	hit.staggers = staggers
	return hit


func _lost() -> float:
	return hero.max_health - hero.health


func _check_sheets() -> void:
	var missing: Array[String] = []
	for mob: String in HOMES.values():
		var sheet := TdPacks.sheet_of(TdEnemy.Kind.LOCAL, mob)
		var wanted: Array[String] = ["idle", "walk", "windup", "strike", "stagger"]
		if MORE_ACTIONS.has(mob):
			wanted.append(MORE_ACTIONS[mob])
		for action: String in wanted:
			if not sheet.actions.has(action):
				missing.append("%s 少了 %s" % [mob, action])
				continue
			var spots: Array = sheet.lamps.get(action, [])
			if mob in MARKED and spots.size() != sheet.count(action) * FigureSheet.DIRECTIONS:
				missing.append("%s 的 %s 沒標位置" % [mob, action])
	for dream: String in HOMES:
		var theme := load("res://data/dreams/%s/theme.tres" % dream) as DreamTheme
		if String(theme.mob) != HOMES[dream]:
			missing.append("%s 沒有自己的怪" % dream)
	run._check("十張地圖都有自己的怪，動作圖齊全", missing.is_empty(), "、".join(missing))


## 四種人：一直走、站著、站著揮打、走出圈外。只有一直走的會中。
func _check_signal() -> void:
	var losses: Array[float] = []
	var drags: Array[float] = []
	for way: int in 4:
		_enter("signal")
		var foe := _wake(Vector2(-60, 0))
		_until_state(foe, TdEnemy.State.WINDUP)
		var waited := 0.0
		while foe.state == TdEnemy.State.WINDUP:
			var turn := Vector2.from_angle(waited * 9.0)
			hero.move_direction = [turn, Vector2.ZERO, Vector2.ZERO, Vector2.RIGHT][way]
			hero.attack_held = way == 2
			hero.look = Vector2.RIGHT
			_tick()
			waited += STEP
		losses.append(_lost())
		drags.append(hero.drag)
		_tick(MobSignal.SLOW_TIME + 0.1)
		drags.append(hero.drag)
	var is_right: bool = losses[0] == MobSignal.HARM and drags[0] > 0.3 and drags[1] == 0.0
	run._check("紅燈：圈裡還在走的人會痛，還會慢一陣子", is_right, "%s %s" % [losses, drags])
	is_right = losses[1] == 0.0 and losses[2] == 0.0 and losses[3] == 0.0
	run._check("紅燈：站住、站著打、走出圈都沒事", is_right and drags[2] == 0.0)


## 停完換砸，砸是紅色的；光站著打會挨這一下，走開就沒事。
func _check_slam() -> void:
	var losses: Array[float] = []
	var is_right := true
	for is_leaving: bool in [false, true]:
		_enter("signal")
		var foe := _wake(Vector2(-40, 0)) as MobSignal
		_until_state(foe, TdEnemy.State.RECOVER)
		is_right = is_right and _lost() == 0.0 and not foe.is_warning()
		var waited := _until(foe.is_warning)
		is_right = is_right and waited > 1.0
		waited = 0.0
		while foe.state == TdEnemy.State.WINDUP:
			hero.move_direction = Vector2.RIGHT if is_leaving else Vector2.ZERO
			_tick()
			waited += STEP
		is_right = is_right and waited >= 0.5
		_until_state(foe, TdEnemy.State.WINDUP)
		is_right = is_right and foe._is_stop
		losses.append(_lost())
	is_right = is_right and losses == [MobSignal.HARM, 0.0]
	run._check("紅燈：停完會砸一下，走開就沒事，然後又停", is_right, str(losses))


## 凍住的夢會叫牠們單獨出來當強敵：站著不走、面對著一直打，不能沒事。
## 別的地方乘上去的倍率也不能被蓋掉。
func _check_alone() -> void:
	var told: Array[String] = []
	for mob: String in HOMES.values():
		_enter(mob)
		var foe := _wake(Vector2(60, 0))
		foe.toughness *= 12.0
		foe.health = foe.max_health
		foe.damage *= 1.5
		foe.move_speed *= 1.25
		foe.windup_time *= 0.85
		foe.recover_time *= 0.7
		foe.give_shield(40.0)
		var wanted := [foe.damage, foe.move_speed]
		var before := hero.health
		var hurt := 0.0
		hero.attack_held = true
		for index: int in 60 * 9:
			if not foe.is_alive():
				break
			hero.look = (foe.ground - hero.ground).normalized()
			_tick()
			hurt = maxf(hurt, before - hero.health)
			hero.heal(100.0)
		hero.attack_held = false
		foe.receive(_hit(99999.0), Vector2.RIGHT)
		# 球會一直被打飛，本來就炸不到人，也不會單獨出現。
		var is_harmless := hurt <= 0.0 and mob != "ball"
		if is_harmless or foe.is_alive() or wanted != [foe.damage, foe.move_speed]:
			told.append("%s %.0f" % [mob, hurt])
	_enter("gurney")
	var bed := _wake(Vector2(-120, 0)) as MobGurney
	bed.windup_time *= 0.8
	bed._bounce()
	bed._approach(STEP, hero)
	var is_kept := is_equal_approx(bed.windup_time, MobGurney.WAIT * 0.8)
	run._check("單獨一隻也有得打，外面調的數值不會被蓋掉", told.is_empty() and is_kept, str(told))


## 衝到底撞牆，先畫預告再彈出去，最後歪在那裡。每個方向都試，不能卡進牆裡。
func _check_gurney() -> void:
	var is_right := true
	var bounced := 0
	for turn: int in 12:
		_enter("gurney")
		var way := Vector2.from_angle(TAU * turn / 12.0 + 0.1)
		var foe := _wake(Vector2.ZERO) as MobGurney
		foe.aim = way
		foe.lane_length = 280.0
		hero.place(home - way * 60.0)
		# 一直往前，撞到牆為止。
		foe._enter(TdEnemy.State.STRIKE)
		while foe.state == TdEnemy.State.STRIKE:
			foe.state_time = 0.0
			foe.tick(STEP)
			is_right = is_right and room.map.fits(foe.ground, 13.0)
		if foe.state != TdEnemy.State.WINDUP:
			continue
		bounced += 1
		var stood := foe.ground
		is_right = is_right and foe.is_warning() and foe.lane_length >= MobGurney.BOUNCE_LEAST
		is_right = is_right and foe.aim.dot(way) < 0.99
		for index: int in roundi(0.4 / STEP):
			foe.tick(STEP)
		is_right = is_right and foe.ground == stood and foe.state == TdEnemy.State.WINDUP
		while foe.state in [TdEnemy.State.WINDUP, TdEnemy.State.STRIKE]:
			foe.tick(STEP)
			is_right = is_right and room.map.fits(foe.ground, 13.0)
		is_right = is_right and foe.state == TdEnemy.State.RECOVER and foe.action == "tilt"
		is_right = is_right and foe.ground.distance_to(stood) > 40.0
	run._check("空輪床：撞牆會先預告再彈一次，只彈一次", is_right and bounced >= 9, "%d 次" % bounced)
	var losses: Array[float] = []
	for is_aside: bool in [false, true]:
		_enter("gurney")
		var foe := _wake(Vector2(-120, 0))
		_until_state(foe, TdEnemy.State.WINDUP)
		if is_aside:
			hero.move_direction = Vector2.DOWN
			_tick(0.4)
			hero.move_direction = Vector2.ZERO
		_until_state(foe, TdEnemy.State.STRIKE)
		_until(func() -> bool: return foe.state != TdEnemy.State.STRIKE)
		losses.append(_lost())
	run._check(
		"空輪床：往旁邊讓開就撞不到", losses[0] == MobGurney.HARM and losses[1] == 0.0, str(losses)
	)


func _check_parcel() -> void:
	_enter("parcel")
	var foe := _put(Vector2(-90, 0)) as MobParcel
	_tick(3.0)
	var is_right := foe.state == TdEnemy.State.SLEEP and foe.action == "shut"
	is_right = is_right and foe.ground == home + Vector2(-90, 0)
	hero.place(foe.ground + Vector2(50, 0))
	var waited := _until_state(foe, TdEnemy.State.WINDUP)
	is_right = is_right and waited >= 0.0 and waited < 0.5
	_until_state(foe, TdEnemy.State.RECOVER)
	is_right = is_right and _lost() == MobParcel.HARM
	run._check("包裹：平常是箱子，走近才跳起來咬", is_right)
	# 嘴還開著照樣痛，闔上只有一半，重擊也打不開。
	var falls: Array[float] = []
	for index: int in 2:
		var before := foe.health
		foe.receive(_hit(20.0, index == 1), Vector2.LEFT)
		falls.append(before - foe.health)
		_until(foe.is_shut)
	is_right = falls == [20.0, 10.0] and foe.state == TdEnemy.State.RECOVER
	_until_state(foe, TdEnemy.State.APPROACH)
	run._check("包裹：闔上時傷害少一半，之後會再打開", is_right and not foe.is_shut(), str(falls))
	_enter("parcel")
	foe = _wake(Vector2(-44, 0)) as MobParcel
	_until_state(foe, TdEnemy.State.WINDUP)
	hero.move_direction = Vector2.RIGHT
	_until_state(foe, TdEnemy.State.RECOVER)
	is_right = _lost() == 0.0
	hero.place(home + Vector2(-44, 0) + Vector2(0, MobParcel.LEASH + 60.0))
	hero.move_direction = Vector2.ZERO
	foe._enter(TdEnemy.State.APPROACH)
	foe.tick(STEP)
	is_right = is_right and foe.state == TdEnemy.State.SLEEP
	run._check("包裹：退開就咬不到，走遠了又裝成箱子", is_right)


func _stuck() -> int:
	return hero.get_tree().get_nodes_in_group(MobSlips.STUCK).size()


func _check_slips() -> void:
	_enter("slips")
	for index: int in 5:
		_wake(Vector2.from_angle(TAU * index / 5.0) * 80.0)
	var most := 0
	for index: int in 60 * 6:
		_tick()
		hero.heal(100.0)
		most = maxi(most, _stuck())
	run._check("便條：會貼在身上，最多三張", most == MobSlips.MOST, "%d 張" % most)
	# 揮打兩下，或過 4 秒。
	var held: Array[float] = []
	for is_swinging: bool in [true, false]:
		_enter("slips")
		var foe := _wake(Vector2(-80, 0)) as MobSlips
		_until(foe.is_clinging)
		var is_slow := hero.drag > 0.2 and not foe in hero.living_enemies()
		hero.attack_held = is_swinging
		held.append(_until(func() -> bool: return not foe.is_clinging()) if is_slow else -1.0)
		hero.attack_held = false
		_tick(0.2)
		held.append(hero.drag)
	var is_right := held[0] > 0.0 and held[0] < 0.9 and held[1] == 0.0
	is_right = is_right and absf(held[2] - MobSlips.CLING_TIME) < 0.1 and held[3] == 0.0
	run._check("便條：揮打兩下或過 4 秒會掉，掉了就不慢", is_right, str(held))
	_enter("slips")
	var slip := _wake(Vector2(-80, 0))
	_until_state(slip, TdEnemy.State.WINDUP)
	hero.move_direction = slip.aim.orthogonal()
	_until_state(slip, TdEnemy.State.RECOVER)
	run._check("便條：往旁邊走，牠就撲空", _lost() == 0.0 and _stuck() == 0)


func _copies() -> Array[TdEnemy]:
	return room.enemies().filter(func(foe: TdEnemy) -> bool:
		return foe.has_meta(&"copy") and foe.is_alive())


func _check_copier() -> void:
	_enter("copier")
	hero.place(home + Vector2(130, 0))
	var kept := [_put(Vector2.ZERO, TdEnemy.Kind.SHADE), _put(Vector2(0, 40), TdEnemy.Kind.BEAST)]
	var foe := _wake(Vector2(-60, 0))
	var most := 0
	for index: int in 60 * 26:
		for friend: TdEnemy in kept:
			friend.state = TdEnemy.State.RECOVER
			friend.state_time = 0.0
		foe.place(home + Vector2(-60, 0))
		for copy: TdEnemy in _copies():
			copy.state_time = 0.0
			copy.state = TdEnemy.State.RECOVER
		_tick()
		most = maxi(most, _copies().size())
	var made := _copies()
	var is_right := most == 2 and made.size() == 2
	for copy: TdEnemy in made:
		var original: TdEnemy = kept[1] if copy.kind == TdEnemy.Kind.BEAST else kept[0]
		is_right = is_right and is_equal_approx(copy.max_health, original.max_health * 0.3)
		is_right = is_right and not copy.has_meta(&"drop") and room.map.fits(copy.ground, 9.0)
	run._check("影印機：最多同時兩份，體力三成，不會掉東西", is_right, "%d 份" % most)
	if made.is_empty():
		return
	made[0].receive(_hit(9999.0), Vector2.RIGHT)
	is_right = not room.exit_marker.is_open and room._loot.is_empty()
	foe.receive(_hit(9999.0), Vector2.RIGHT)
	_tick(0.1)
	is_right = is_right and _copies().is_empty()
	is_right = is_right and (kept[0] as TdEnemy).is_alive() and (kept[1] as TdEnemy).is_alive()
	run._check("影印機：機器倒了，印出來的一起散掉，本人還在", is_right)
	# 掃到一半打斷，或原稿先倒，都印不成。
	is_right = true
	for is_break: bool in [true, false]:
		_enter("copier")
		hero.place(home + Vector2(130, 0))
		var friend := _put(Vector2.ZERO, TdEnemy.Kind.SHADE)
		friend.state = TdEnemy.State.RECOVER
		friend.recover_time = 99.0
		foe = _wake(Vector2(-60, 0))
		is_right = is_right and _until_state(foe, TdEnemy.State.WINDUP) >= 1.0
		_tick(0.5)
		if is_break:
			foe.receive(_hit(5.0, true), Vector2.LEFT)
		else:
			friend.receive(_hit(9999.0), Vector2.RIGHT)
		_tick(0.6)
		is_right = is_right and _copies().is_empty()
	run._check("影印機：打斷牠或先打倒原稿，就印不成", is_right)


func _check_rider() -> void:
	_enter("rider")
	var foe := _wake(Vector2(130, 0))
	var before := foe.ground
	_tick(2.0)
	var is_right := foe.ground == before
	hero.look = Vector2.LEFT
	hero.aim = Vector2.LEFT
	_tick(0.25)
	var near := foe.ground.distance_to(home)
	is_right = is_right and near < 100.0
	hero.look = Vector2.RIGHT
	before = foe.ground
	_tick(1.0)
	is_right = is_right and foe.ground == before and foe.state == TdEnemy.State.APPROACH
	run._check("乘客：看著就不動，轉開會靠近，轉回去停在半路", is_right, "剩 %.0f" % near)
	hero.look = Vector2.LEFT
	var waited := _until_state(foe, TdEnemy.State.WINDUP)
	# 手舉起來了，這時才轉過去也停不了。
	hero.look = Vector2.RIGHT
	_until_state(foe, TdEnemy.State.RECOVER)
	var lost := _lost()
	is_right = waited >= 0.0 and waited < 0.6 and lost == MobRider.HARM
	_enter("rider")
	hero.look = Vector2.LEFT
	hero.aim = Vector2.LEFT
	foe = _wake(Vector2(60, 0))
	_until_state(foe, TdEnemy.State.WINDUP)
	hero.move_direction = Vector2.LEFT
	_until_state(foe, TdEnemy.State.RECOVER)
	run._check("乘客：貼上來打得到，看到預告走開就沒事", is_right and _lost() == 0.0, "扣 %.0f" % lost)


func _check_bud() -> void:
	_enter("bud")
	var foe := _wake(Vector2(-100, 0)) as MobBud
	var before := foe.ground
	_until_state(foe, TdEnemy.State.STRIKE)
	_tick()
	var lost := _lost()
	var first := foe._turn
	var is_right := lost == MobBud.HARM and foe._lanes.size() == MobBud.LANES
	hero.heal(100.0)
	foe.receive(_hit(1.0), Vector2.RIGHT)
	foe._knockback = Vector2(300, 0)
	foe.recover_time = 0.1
	_until_state(foe, TdEnemy.State.WINDUP)
	is_right = is_right and absf(foe._turn - first) > 0.1 and foe.ground == before
	run._check("花苞：六道花瓣，每次轉一點，推不動", is_right)
	# 站在兩道中間，十次都不會中。
	is_right = true
	for index: int in 10:
		_until_state(foe, TdEnemy.State.WINDUP)
		var way := Vector2.from_angle(foe._turn + PI / MobBud.LANES)
		hero.place(foe.ground + way * 60.0)
		_until_state(foe, TdEnemy.State.RECOVER)
	is_right = _lost() == 0.0
	run._check("花苞：站在兩道中間就沒事", is_right)
	var rules := room.world.get_children().filter(func(node: Node) -> bool:
		return node is TdRuleFlowers and not node.is_queued_for_deletion())
	var rule: TdRuleFlowers = rules[0]
	rule.patches.clear()
	foe.receive(_hit(9999.0), Vector2.RIGHT)
	hero.place(foe.ground)
	for index: int in 180:
		rule._tick(STEP)
	is_right = rule.patches.size() == 1 and is_equal_approx(hero.drag, TdRuleFlowers.SLOW)
	is_right = is_right and is_equal_approx(rule.patches[0].size, MobBud.PATCH)
	hero.swung.emit(0)
	is_right = is_right and rule.patches[0].size < 0.3
	run._check("花苞：倒下留一小片花，揮打會散", is_right)


func _check_ball() -> void:
	_enter("ball")
	hero.place(home + Vector2(200, 0))
	var foe := _wake(Vector2(-60, 0)) as MobBall
	var waited := _until_state(foe, TdEnemy.State.WINDUP, 9.0)
	var is_right := absf(waited - MobBall.BEAT * MobBall.START) < 0.1 and foe.number == 0
	hero.place(foe.ground + Vector2(40, 0))
	var friend := _put(foe.ground - home + Vector2(-40, 0), TdEnemy.Kind.SHADE)
	friend.max_health = 200.0
	friend.health = 200.0
	waited = _until(func() -> bool: return not foe.is_alive())
	is_right = is_right and waited >= 0.55 and _lost() == MobBall.HARM and friend.health < 150.0
	run._check("開獎球：數到零先閃再炸，敵我都傷", is_right)
	_enter("ball")
	foe = _wake(Vector2(40, 0)) as MobBall
	for push: float in [60.0, 70.0, 220.0]:
		var hit := _hit(20.0)
		hit.knockback = push
		foe.receive(hit, Vector2.RIGHT)
		_tick(0.2)
	is_right = foe.number == 0 and foe.state == TdEnemy.State.WINDUP
	is_right = is_right and foe.ground.distance_to(home) > 100.0
	var far := foe.ground.distance_to(home)
	_until(func() -> bool: return not foe.is_alive())
	is_right = is_right and _lost() == 0.0
	run._check("開獎球：打三下就到零，會被打飛，炸不到自己", is_right, "飛到 %.0f" % far)
	_enter("ball")
	foe = _wake(Vector2(30, 0)) as MobBall
	foe.receive(_hit(9999.0), Vector2.RIGHT)
	_tick(1.5)
	run._check("開獎球：先打壞就不會炸", _lost() == 0.0)


func _check_bird() -> void:
	_enter("bird")
	var one := _wake(Vector2(-60, -60)) as MobBird
	var two := _wake(Vector2(60, 60)) as MobBird
	_tick()
	var lead := one if one._is_lead else two
	var is_right := one.mate == two and two.mate == one
	var waited := _until(func() -> bool: return lead.wire == MobBird.Wire.WARN)
	is_right = is_right and waited >= MobBird.REST - 0.1
	waited = _until(func() -> bool: return lead.wire == MobBird.Wire.LIVE)
	is_right = is_right and waited >= 0.75
	_tick()
	is_right = is_right and _lost() == MobBird.PECK * MobBird.SHOCK
	_until(func() -> bool: return lead.wire == MobBird.Wire.COLD)
	# 熄掉的時候站在線上也沒事。
	hero.heal(100.0)
	_until(func() -> bool: return lead.wire == MobBird.Wire.WARN)
	is_right = is_right and _lost() == 0.0
	run._check("電線鳥：先變紅再通電，熄掉可以穿過", is_right)
	hero.place(hero.ground + (two.ground - one.ground).normalized().orthogonal() * 26.0)
	_until(func() -> bool: return lead.wire == MobBird.Wire.LIVE)
	_until(func() -> bool: return lead.wire == MobBird.Wire.COLD)
	run._check("電線鳥：離開紅線就電不到", _lost() == 0.0)
	is_right = true
	for index: int in 2:
		_enter("bird")
		one = _wake(Vector2(-60, -60)) as MobBird
		two = _wake(Vector2(60, 60)) as MobBird
		_until(func() -> bool: return MobBird.Wire.LIVE in [one.wire, two.wire])
		var fallen := [one, two][index] as MobBird
		var other := [two, one][index] as MobBird
		fallen.receive(_hit(9999.0), Vector2.RIGHT)
		hero.heal(100.0)
		_tick(1.8)
		is_right = is_right and other.action == "fall" and other.state == TdEnemy.State.STAGGER
		is_right = is_right and other.wire == MobBird.Wire.COLD and _lost() == 0.0
		# 醒來之後自己一隻也會啄人。
		is_right = is_right and _until(func() -> bool: return _lost() == MobBird.PECK) > 0.0
	run._check("電線鳥：打倒一隻，另一隻摔下來愣兩秒", is_right)
	_check_narrow()


## 電線桿地圖的窄路上，主角站著不動，兩隻鳥也一定會動手。
func _check_narrow() -> void:
	room.dream_index = RunnerScript.DREAMS.find(HOMES.find_key("bird"))
	var idle := 0
	var total := 0
	for map_seed: int in range(1, 5):
		room.build_now(map_seed)
		var narrow: Array[Vector2i] = []
		for y: int in room.map.size.y:
			for x: int in room.map.size.x:
				if _is_narrow(Vector2i(x, y)):
					narrow.append(Vector2i(x, y))
		# 整張地圖平均挑四處。
		for pick: int in mini(narrow.size(), 4):
			var cell := narrow[pick * narrow.size() / 4]
			run._clear_enemies()
			_stand(TdMap.cell_center(cell))
			home = hero.ground
			room.map.update_distance(hero.ground)
			for offset: Vector2 in [Vector2(-9, 0), Vector2(9, 0)]:
				_wake(offset)
			total += 1
			idle += int(_until(func() -> bool: return _lost() > 0.0) < 0.0)
	run._check("電線鳥：窄路上不會停在人身上什麼都不做", idle == 0 and total >= 8,
		"%d／%d 處沒動手" % [idle, total])


## 四邊至少有一組對面都不能走。
func _is_narrow(cell: Vector2i) -> bool:
	var map := room.map
	if not map.is_walkable(cell):
		return false
	for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		if not map.is_walkable(cell + way) and not map.is_walkable(cell - way):
			return true
	return false


func _check_eyes() -> void:
	_enter("eyes")
	var foe := _put(Vector2(-155, 0))
	_tick(0.3)
	var is_right := foe.state == TdEnemy.State.APPROACH and foe.figure.self_modulate.a == 0.0
	_until_state(foe, TdEnemy.State.WINDUP)
	var stood := foe.ground
	_tick(1.0)
	is_right = is_right and foe.ground == stood and foe.figure.self_modulate.a == 1.0
	var waited := _until_state(foe, TdEnemy.State.STRIKE)
	is_right = is_right and waited > 0.1
	_until_state(foe, TdEnemy.State.RECOVER)
	is_right = is_right and _lost() == MobEyes.HARM
	run._check("眼睛：暗處看不到身體，照到會僵住再衝過來", is_right)
	_enter("eyes")
	foe = _wake(Vector2(-120, 0))
	_until_state(foe, TdEnemy.State.WINDUP)
	hero.move_direction = Vector2.DOWN
	_tick(0.4)
	hero.move_direction = Vector2.ZERO
	_until_state(foe, TdEnemy.State.RECOVER)
	is_right = _lost() == 0.0 and (foe.ground - hero.ground).dot(foe.aim) > 40.0
	waited = _until_state(foe, TdEnemy.State.APPROACH)
	run._check("眼睛：讓開就衝過頭，會停很久", is_right and waited > 1.8, "停 %.1f 秒" % waited)


## 花、紅燈、便條一起拖：乘在一起算，有上限，也不會互相蓋掉。
func _check_drag() -> void:
	_enter("signal")
	hero.drag = 0.42
	hero.drags[7] = Vector2(0.3, 1.0)
	var is_right := absf(hero.drag - (1.0 - 0.58 * 0.7)) < 0.001
	hero.drag = 0.0
	is_right = is_right and absf(hero.drag - 0.3) < 0.001
	for index: int in 6:
		hero.drags[index + 10] = Vector2(0.4, 1.0)
	is_right = is_right and is_equal_approx(hero.drag, TdPlayer.DRAG_MOST)
	_tick(1.1)
	run._check("好幾樣東西一起拖，會一起算，時間到各自消失", is_right and hero.drag == 0.0)


## 新手第二晚就會遇到：一下不超過兩成體力，預告不少於 0.4 秒。單子的倍率也要吃得到。
func _check_numbers() -> void:
	var told: Array[String] = []
	for mob: String in HOMES.values():
		var foe := TdPacks.make(TdEnemy.Kind.LOCAL, mob)
		var before := foe.max_health
		foe.toughness = 2.0
		var is_right := foe.kind == TdEnemy.Kind.LOCAL and foe.max_health == before * 2.0
		is_right = is_right and foe.damage <= 20.0 and foe.windup_time >= 0.4
		if not is_right:
			told.append(mob)
		# 體力條和預告是進場景才掛上去的，沒進過場景就釋放會漏掉。
		run.add_child(foe)
		foe.free()
	var is_right := MobBird.PECK * MobBird.SHOCK <= 20.0 and MobBird.WARN >= 0.4
	is_right = is_right and MobSignal.SLAM_WAIT >= 0.4
	is_right = is_right and MobGurney.WAIT * MobGurney.BOUNCE_SHARE >= 0.4
	run._check("十種都不會一下扣超過兩成，都先預告", told.is_empty() and is_right, str(told))


## 倒戈之後打同伴，不打主角。主角就站在旁邊。
func _check_charm() -> void:
	var told: Array[String] = []
	for mob: String in HOMES.values():
		_enter(mob)
		var foe := _wake(Vector2(-24, 0))
		var friend := _wake(Vector2(20, 30), TdEnemy.Kind.SHADE)
		friend.max_health = 9999.0
		friend.health = 9999.0
		foe.charm_more = 2.0
		foe.add_charm(100.0)
		if mob == "ball":
			(foe as MobBall).number = 1
		var is_safe := foe.is_charmed()
		for index: int in 60 * 8:
			# 同伴站著不動，主角在旁邊走來走去。
			friend.state = TdEnemy.State.RECOVER
			friend.state_time = 0.0
			hero.move_direction = Vector2.from_angle(index * 0.2)
			_tick()
			if not foe.is_alive() or not foe.is_charmed():
				break
			is_safe = is_safe and _lost() == 0.0
		if not is_safe or friend.health >= 9999.0 or hero.drag > 0.0:
			told.append("%s %.0f" % [mob, _lost()])
	run._check("十種倒戈之後都打同伴，不傷主角", told.is_empty(), "、".join(told))


## 乘客和輪床最快，從地圖另一頭走過來也不能卡住。
func _check_paths() -> void:
	var told: Array[String] = []
	for mob: String in ["rider", "gurney", "signal", "eyes"]:
		for map_seed: int in [3, 4, 5]:
			room.dream_index = RunnerScript.DREAMS.find(HOMES.find_key(mob))
			room.build_now(map_seed)
			run._hold()
			run._clear_enemies()
			home = TdMap.cell_center(room.map.exit_cell)
			_stand(hero.ground)
			hero.look = Vector2.ZERO
			hero.aim = Vector2.ZERO
			var foe := _wake(Vector2.ZERO)
			room.map.update_distance(hero.ground)
			var steps := room.map.distance_at(room.map.exit_cell)
			var waited := 0.0
			while foe.state == TdEnemy.State.APPROACH and waited < steps * 32.0 / foe.move_speed * 1.6:
				foe.tick(STEP)
				waited += STEP
			if foe.state != TdEnemy.State.WINDUP:
				told.append("%s %d" % [mob, map_seed])
	run._check("乘客、輪床、紅燈、眼睛都找得到路", told.is_empty(), "、".join(told))


## 真的地圖、真的一群，讓引擎自己跑：打、倒戈、打倒、回到起點、主角倒下，再換下一張。
func _check_engine() -> void:
	var log := ErrorLog.new()
	OS.add_logger(log)
	Engine.physics_ticks_per_second = 480
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 32
	var told: Array[String] = []
	for dream: String in HOMES:
		var problem: String = await _live(dream)
		if problem != "":
			told.append("%s %s" % [HOMES[dream], problem])
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8
	OS.remove_logger(log)
	told.append_array(log.found.slice(0, 4))
	run._check("十種讓引擎自己跑，倒下、倒戈、重來都沒留下東西", told.is_empty(), "；".join(told))


func _locals() -> Array[TdEnemy]:
	return room.enemies().filter(func(foe: TdEnemy) -> bool:
		return foe.kind == TdEnemy.Kind.LOCAL and foe.is_alive())


func _live(dream: String) -> String:
	room.dream_index = RunnerScript.DREAMS.find(dream)
	room.build_now(5)
	run._hold()
	var had := _locals().size()
	if had == 0:
		return "沒有出現"
	for turn: int in 2:
		for foe: TdEnemy in room.enemies():
			foe.set_physics_process(true)
		hero.set_physics_process(true)
		var mobs := _locals()
		_stand(mobs[0].ground)
		for index: int in 60 * 9:
			hero.move_direction = Vector2.from_angle(index * 0.05) if index % 90 < 60 else Vector2.ZERO
			hero.look = Vector2.from_angle(index * 0.03)
			hero.attack_held = index % 200 > 120
			if index % 12 == 0:
				room.map.update_distance(hero.ground)
			if index == 150 and is_instance_valid(mobs[0]):
				mobs[0].add_charm(100.0)
			if index == 420:
				for foe: Variant in mobs:
					if is_instance_valid(foe) and (foe as TdEnemy).is_alive():
						(foe as TdEnemy).receive(_hit(9999.0), Vector2.RIGHT)
						break
			await run.get_tree().physics_frame
			hero.heal(100.0)
		if turn == 0:
			# 走進門又回到起點，同一群人站回原地。
			room._go_round()
			if _locals().size() != had or not _copies().is_empty() or _stuck() > 0:
				return "重來之後不一樣"
	hero.receive(run._big_hit(), Vector2.RIGHT)
	for index: int in 60:
		await run.get_tree().physics_frame
	hero.set_physics_process(false)
	if _stuck() > 0:
		return "主角倒下還貼著"
	room.build_arena(3)
	run._hold()
	await run.get_tree().process_frame
	await run.get_tree().process_frame
	if not _locals().is_empty() or not _copies().is_empty() or hero.drag != 0.0 or _stuck() > 0:
		return "進王的場地還有東西"
	return ""
