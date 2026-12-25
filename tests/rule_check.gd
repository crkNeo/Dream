class_name RuleCheck
extends RefCounted
## 夢的規則「被追」「越來越暗」，和熟客技能的烙印。由 topdown_runner 帶著跑，借它的房間。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const Kit := preload("res://tests/kit.gd")
const STEP := 1.0 / 60.0

var run: RunnerScript
var room: TdRoom
var hero: TdPlayer


func _init(host: RunnerScript) -> void:
	run = host
	room = host._room
	hero = host._player


func all() -> void:
	_check_chaser()
	_check_dim()
	_check_sensor()
	_check_alarm()
	room.dream_index = 0
	run._reset()
	_check_chase_brand()
	await _check_whisper_brand()
	hero.branded.clear()
	Kit.wear(hero, Kit.PAWN)
	run._reset()


func _chasers() -> Array[TdChaser]:
	var found: Array[TdChaser] = []
	for child: Node in room.world.get_children():
		if child is TdChaser and not child.is_queued_for_deletion():
			found.append(child as TdChaser)
	return found


func _enter(place: String) -> void:
	room.dream_index = RunnerScript.DREAMS.find(place)
	room.build_arena(3)
	run._hold()
	hero.revive_at(hero.ground)
	hero.move_direction = Vector2.ZERO


func _check_chaser() -> void:
	_enter("hospital")
	room.boss.place(hero.ground + Vector2(400, 0))
	var chaser := _chasers()[0]
	run._play(6.0)
	run._check("踏出第一步才開始跟", hero.health == hero.max_health and chaser._marks.is_empty())
	hero.place(hero.ground + Vector2(2, 0))
	run._play(4.8)
	var is_right := _chasers().size() == 1 and hero.health == hero.max_health
	run._play(0.4)
	var lost := hero.max_health - hero.health
	is_right = is_right and is_equal_approx(lost, room.theme.chase_harm) and not chaser.is_here
	run._play(4.5)
	is_right = is_right and is_equal_approx(hero.max_health - hero.health, lost)
	run._check("Ines 的夢：停 5 秒會被追上，追上後從頭跟起", is_right, "扣 %.0f" % lost)
	# 一直走就不會被追上，他會停在五秒前的地方。
	hero.revive_at(hero.ground)
	chaser._marks.clear()
	chaser._poses.clear()
	var spots: Array[Vector2] = []
	for index: int in 600:
		var angle := index * STEP * TAU / 8.0
		hero.place(room.boss.ground - Vector2(400, 0) + Vector2.from_angle(angle) * 60.0)
		spots.append(hero.ground)
		chaser.advance(STEP)
	is_right = hero.health == hero.max_health and chaser.is_here
	is_right = is_right and chaser.ground.distance_to(spots[-301]) < 4.0
	# 閃避的時候可以穿過去。
	hero.place(chaser.ground)
	hero.protect(1.0)
	chaser.advance(STEP)
	is_right = is_right and hero.health == hero.max_health and chaser.is_here
	hero._invulnerable_left = 0.0
	hero.place(chaser.ground)
	chaser.advance(STEP)
	is_right = is_right and hero.health < hero.max_health
	run._check("一直走就追不上，閃避可以穿過他", is_right)
	# 打贏王就不再追，慢慢撿東西。
	hero.revive_at(hero.ground)
	room.boss.hurt_quietly(99999.0)
	var is_over := room.exit_marker.is_open and _chasers().is_empty()
	run._play(6.0)
	run._check("打倒王就不再追", is_over and hero.health == hero.max_health)
	_enter("chased")
	run._check("別的夢沒有人跟著", _chasers().is_empty())


func _check_dim() -> void:
	_enter("doors")
	var is_right := hero.glow == 1.0
	for index: int in 600:
		room._tick_dim(STEP)
	is_right = is_right and absf(hero.glow - 0.5) < 0.01
	for index: int in 900:
		room._tick_dim(STEP)
	is_right = is_right and hero.glow == 0.0
	# 揮打打中一次亮一截，一次打到幾個都一樣；揮空不算。
	hero.look = Vector2.RIGHT
	room.boss.place(hero.ground + Vector2(400, 0))
	hero.press_attack()
	run._play(0.8)
	is_right = is_right and hero.glow == 0.0
	var foes := run._gather([Vector2(32, -6), Vector2(32, 10)])
	hero.press_attack()
	run._play(0.8)
	is_right = is_right and is_equal_approx(hero.glow, Damage.GLOW_BACK)
	is_right = is_right and foes[0].health < foes[0].max_health and foes[1].health < foes[1].max_health
	# 連發補的第二道、被閃掉的都不算。
	hero.glow = 0.0
	hero.links = {Story.LANTERN: SupportSet.new()}
	hero.links[Story.LANTERN].add(Links.find(&"again"))
	run._gather([Vector2(32, 0)])
	hero.press_attack()
	run._play(1.0)
	is_right = is_right and is_equal_approx(hero.glow, Damage.GLOW_BACK)
	hero.links.clear()
	hero.glow = 0.0
	var ghost := run._gather([Vector2(32, 0)])[0]
	ghost.has_foresight = true
	hero.press_attack()
	run._play(0.3)
	is_right = is_right and hero.glow == 0.0 and ghost.health == ghost.max_health
	run._check("Paul 的夢：20 秒暗下來，揮打打中才亮，一揮一次", is_right, "%.2f" % hero.glow)
	# 最暗時每一招都是六成，揮打不受影響。
	room.dream_index = 0
	run._reset()
	var told: Array[String] = []
	is_right = true
	for id: String in [
		"ticket", "bell", "stamp", "chase", "teeth", "shadow", "whisper", "alarm", "lantern"
	]:
		var home := hero.ground
		var falls: Array[float] = []
		for glow: float in [1.0, 0.0]:
			hero.place(home)
			hero.glow = glow
			var foe := run._use(id, [])
			falls.append(foe.max_health - foe.health)
		var ratio := falls[1] / falls[0]
		told.append("%s %.2f" % [id, ratio])
		is_right = is_right and absf(ratio - (1.0 if id == "lantern" else Damage.DARK_POWER)) < 0.03
		hero.place(home)
	hero.glow = 0.0
	_enter("doors")
	is_right = is_right and hero.glow == 1.0
	run._check("最暗時技能剩六成，揮打一樣痛，進王場地會亮回來", is_right, "、".join(told))


## 燈先閃一秒再亮五秒，每十秒一次；只有站在光裡不能放技能，揮打可以。
func _check_sensor() -> void:
	_enter("office")
	Kit.wear(hero, ["ticket", "bell", "stamp"])
	room.boss.place(hero.ground + Vector2(400, 0))
	var found := room.world.get_children().filter(
		func(node: Node) -> bool: return node is TdSensor and not node.is_queued_for_deletion()
	)
	var sensor: TdSensor = found[0]
	run._play(6.0)
	var is_right := found.size() == 1 and sensor._left == room.theme.light_every * 0.4
	var home := hero.ground
	hero.place(home + Vector2(2, 0))
	run._play(4.5)
	is_right = is_right and sensor.is_warning() and not hero.is_lit
	run._play(1.0)
	is_right = is_right and sensor.is_on and hero.is_lit
	hero.press_skill(0)
	run._play(0.2)
	is_right = is_right and hero.casting == null and hero.skills[0].cooldown_left == 0.0
	hero.press_attack()
	run._play(0.1)
	is_right = is_right and hero.state == TdPlayer.State.ATTACK
	run._play(0.8)
	hero.place(home + Vector2(sensor.reach + 10.0, 0))
	run._play(0.1)
	is_right = is_right and not hero.is_lit
	hero.press_skill(0)
	run._play(0.1)
	is_right = is_right and hero.casting == hero.skills[0]
	hero.place(home)
	run._play(4.0)
	is_right = is_right and not sensor.is_on and not hero.is_lit
	run._play(3.6)
	is_right = is_right and sensor.is_warning()
	run._check("Grace 的夢：燈下不能放技能，揮打可以，走出去就好", is_right)
	run._play(1.0)
	is_right = hero.is_lit
	# 自己觸發的那招一樣放不出來。
	is_right = is_right and Trigger.why_not(Skill.create(hero.skills[1].data, hero)) != ""
	room.boss.hurt_quietly(99999.0)
	is_right = is_right and sensor.is_queued_for_deletion()
	_enter("chased")
	is_right = is_right and not hero.is_lit
	run._check("觸發的也放不出來；打倒王燈就關了，別的夢沒有", is_right)


## 鬧鐘震三次，一圈比一圈大：貼著的中三下，外圈的只中最後一下。
func _check_alarm() -> void:
	room.dream_index = 0
	run._reset()
	var way := run._open_direction()
	hero.look = way
	hero.aim = way
	var foes := run._gather([way * 40.0, way * (SkillAlarm.AHEAD + 88.0), way * 170.0])
	for foe: TdEnemy in foes:
		foe.max_health = 9999.0
		foe.health = foe.max_health
	Kit.wear(hero, ["alarm"], [], false)
	var beats: Array[float] = []
	var note := func(_at: Vector2, reach: float, _beat: int) -> void: beats.append(reach)
	hero.alarm_shook.connect(note)
	hero.press_skill(0)
	# 外圈的會被前面的推開，每次震完放回原位才算得準。
	for index: int in 90:
		run._play(STEP)
		foes[1].place(hero.ground + way * (SkillAlarm.AHEAD + 88.0))
	hero.alarm_shook.disconnect(note)
	var one := hero.skills[0].make_hit().amount
	var hits := foes.map(func(foe: TdEnemy) -> int: return roundi((9999.0 - foe.health) / one))
	var is_right := beats.size() == 3 and beats[0] < beats[1] and beats[1] < beats[2]
	is_right = is_right and hits == [3, 1, 0]
	run._check("鬧鐘三連震：旁邊的中三下，外圈的中一下", is_right, "%s %s" % [hits, beats])


## 追擊打倒人，烙印後冷卻馬上好；沒打倒、沒烙印都不會。
func _check_chase_brand() -> void:
	var told: Array[bool] = []
	for way: Vector2i in [Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 1)]:
		hero.branded.assign([&"chase"] if way.x == 1 else [])
		var foe := run._gather([run._open_direction() * 50.0])[0]
		foe.state = TdEnemy.State.APPROACH
		foe.health = 1.0 if way.y == 1 else foe.max_health
		hero.revive_at(hero.ground)
		Kit.wear(hero, ["chase"])
		hero.target_point = foe.ground
		hero.press_skill(0)
		run._play(1.2)
		told.append(hero.skills[0].cooldown_left <= 0.0)
	run._check("烙印「不回頭」：追擊打倒人，冷卻馬上好", told == [true, false, false], str(told))


## 倒戈的回神或倒下都會爆開，沒烙印就不會。
func _check_whisper_brand() -> void:
	var told: Array[bool] = []
	for way: Vector2i in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0)]:
		hero.branded.assign([&"whisper"] if way.x == 1 else [])
		var open := run._open_direction()
		var foes := run._gather([open * 90.0, open * 90.0 + open.orthogonal() * 24.0])
		foes[0].add_charm(Damage.CHARM_FULL)
		var was_charmed := foes[0].is_charmed()
		if way.y == 1:
			foes[0].hurt_quietly(99999.0)
		else:
			foes[0]._charm_left = STEP * 0.5
		foes[0]._tick_charm(STEP)
		await run.get_tree().process_frame
		run._play(0.4)
		told.append(was_charmed and foes[1].health < foes[1].max_health)
	run._check("烙印「叫錯名字」：倒戈的回神或倒下會爆開", told == [true, true, false], str(told))
	# 一排倒戈的只叫醒一個：炸倒別的叛徒，不會一路炸下去。
	hero.branded.assign([&"whisper"])
	var way := run._open_direction()
	var row := run._gather([way * 60.0, way * 110.0, way * 160.0])
	for foe: TdEnemy in row:
		foe.add_charm(Damage.CHARM_FULL)
		foe.health = foe.max_health * 0.3
	row[0]._charm_left = STEP * 0.5
	row[0]._tick_charm(STEP)
	await run.get_tree().process_frame
	run._play(0.8)
	run._check("「叫錯名字」不會連鎖", not row[1].is_alive() and row[2].is_alive())
