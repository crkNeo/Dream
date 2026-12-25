class_name TriggerCheck
extends RefCounted
## 五種觸發輔助：條件、威力、冷卻、不會無限循環。由 topdown_runner 帶著跑，借它的房間。

const RunnerScript := preload("res://tests/topdown_runner.gd")
const Kit := preload("res://tests/kit.gd")
const STEP := 1.0 / 60.0

var run: RunnerScript
var hero: TdPlayer
## 觸發了哪些招，依序。
var fired: Array[StringName] = []


func _init(host: RunnerScript) -> void:
	run = host
	hero = host._player


func all() -> void:
	hero.skill_released.connect(_on_released)
	run._reset()
	_check_crit()
	_check_hurt()
	_check_kill()
	_check_dodge()
	_check_ail()
	_check_strength()
	_check_middle()
	_check_loops()
	_check_far()
	hero.skill_released.disconnect(_on_released)
	hero.links = {}
	Trigger.arm(hero)
	hero.talents = Talents.new()
	Kit.wear(hero, Kit.PAWN)
	run._reset()


func _on_released(skill: Skill) -> void:
	if skill.is_triggered:
		fired.append(skill.data.id)


## 主技能接一顆觸發，指定另一招。回傳旁邊的敵人。
func _set_up(
	main: StringName, gem: StringName, aims: StringName, foes: int = 1, can_crit := false
) -> Array[TdEnemy]:
	var way := run._open_direction()
	var spots: Array[Vector2] = []
	for index: int in foes:
		spots.append(way.rotated(index * 0.5) * 40.0)
	var found := run._gather(spots)
	for foe: TdEnemy in found:
		foe.state = TdEnemy.State.APPROACH
	hero.revive_at(hero.ground)
	hero.talents = Talents.new()
	# vicious 是「不會爆擊」。
	if can_crit:
		hero.talents._sums = {&"crit_rate": 99.0}
	else:
		hero.talents._sums = {&"vicious": 0.00001}
	hero.look = way
	hero.target_point = found[0].ground
	Kit.wear(hero, ["ticket" if main == Story.LANTERN else String(main)])
	var links := SupportSet.new()
	links.add(Links.find(gem), aims)
	hero.links = {main: links}
	Trigger.arm(hero)
	fired.clear()
	return found


func _hurt(share: float) -> void:
	hero._invulnerable_left = 0.0
	hero.health = hero.max_health
	var hit := HitInfo.new()
	hit.amount = hero.max_health * share
	hero.receive(hit, Vector2.RIGHT)
	run._play(0.1)


func _check_crit() -> void:
	_set_up(Story.LANTERN, &"on_crit", &"stamp")
	hero.attack_held = true
	run._play(3.0)
	var is_right := fired.is_empty()
	_set_up(Story.LANTERN, &"on_crit", &"stamp", 1, true)
	hero.attack_held = true
	run._play(3.5)
	# 蓋章原本 6 秒，被觸發是 1.8 秒，3.5 秒內剛好兩次。
	is_right = is_right and fired.size() == 2
	hero.attack_held = false
	run._check("爆擊施放：爆擊才放，冷卻是原本的三成", is_right, str(fired))


func _check_hurt() -> void:
	_set_up(Story.LANTERN, &"on_hurt", &"stamp")
	_hurt(0.10)
	var is_right := fired.is_empty()
	_hurt(0.06)
	is_right = is_right and fired.size() == 1
	# 還在冷卻時受的傷會記著，好了就放。
	_hurt(0.16)
	is_right = is_right and fired.size() == 1
	run._play(2.0)
	is_right = is_right and fired.size() == 2
	# 敵人太遠放不出來，先記著，靠近了才放。
	var foe := _set_up(Story.LANTERN, &"on_hurt", &"bell")[0]
	var near := foe.ground
	foe.ground = hero.ground + (near - hero.ground) * 5.0
	_hurt(0.2)
	is_right = is_right and fired.is_empty()
	foe.ground = near
	run._play(0.1)
	is_right = is_right and fired == [&"bell"]
	run._check("受傷施放：累積失去 15% 睡意就放一次", is_right, str(fired))


func _check_kill() -> void:
	var foes := _set_up(Story.LANTERN, &"on_kill", &"stamp", 3)
	foes[0].health = 1.0
	hero.press_attack()
	run._play(0.6)
	var is_right := not foes[0].is_alive() and fired.size() == 1
	# 後來被觸發的蓋章打到，再倒下就不算主技能打倒的。
	run._play(3.0)
	foes[1].hurt_quietly(99999.0)
	run._play(0.1)
	is_right = is_right and fired.size() == 1
	# 主技能打中之後才被別的東西弄倒，4 秒內也算。
	foes = _set_up(Story.LANTERN, &"on_kill", &"stamp", 2)
	hero.press_attack()
	run._play(0.4)
	foes[0].hurt_quietly(99999.0)
	run._play(0.1)
	is_right = is_right and fired.size() == 1
	# 過了 4 秒就不算。中間被別顆觸發的招打到，標記還在。
	for wait: float in [3.0, 4.5]:
		foes = _set_up(Story.LANTERN, &"on_kill", &"stamp", 2)
		hero.press_attack()
		run._play(0.4)
		var other := HitInfo.new()
		other.cast_by = Skill.create(Links.skill_of(&"shadow"), hero)
		Trigger.mark(foes[0], other)
		for index: int in roundi(wait / STEP):
			foes[0].tick(STEP)
		foes[0].hurt_quietly(99999.0)
		run._play(0.1)
		is_right = is_right and fired.size() == int(wait < 4.0)
	run._check("擊倒施放：打中的敵人倒下就放", is_right, str(fired))
	# 被觸發的招打倒的不算，才不會一路自己放下去。
	foes = _set_up(Story.LANTERN, &"on_kill", &"teeth", 3)
	foes[0].health = 1.0
	hero.press_attack()
	while fired.is_empty() and hero.state_time < 1.0:
		run._play(STEP)
	for foe: TdEnemy in foes:
		foe.hunter = null
		foe.health = minf(foe.health, 1.0)
	run._play(3.0)
	var fallen := foes.filter(func(foe: TdEnemy) -> bool: return not foe.is_alive()).size()
	run._check("被觸發的招打倒敵人，不會再觸發", fired.size() == 1 and fallen >= 2, str(fallen))


func _check_dodge() -> void:
	_set_up(Story.LANTERN, &"on_dodge", &"stamp")
	hero.press_dodge()
	run._play(0.05)
	var is_right := hero.state == TdPlayer.State.DODGE and fired.is_empty()
	var hit := HitInfo.new()
	hit.amount = 5.0
	hero.receive(hit, Vector2.RIGHT)
	hero.receive(hit, Vector2.RIGHT)
	run._play(0.1)
	is_right = is_right and fired.size() == 1 and hero.health == hero.max_health
	run._check("閃避施放：真的閃過攻擊才放", is_right, str(fired))


func _check_ail() -> void:
	var foes := _set_up(&"teeth", &"on_ail", &"stamp")
	hero.press_skill(0)
	run._play(2.5)
	var is_right := fired.size() == 1 and foes[0].panic_count() > 0
	# 已經在恐慌的，再疊不算新的。
	hero.skills[0].cooldown_left = 0.0
	hero.press_skill(0)
	run._play(1.0)
	is_right = is_right and fired.size() == 1
	# 倒戈的不打，旁邊要有第二隻才放得出來。
	foes = _set_up(&"stamp", &"on_ail", &"teeth", 2)
	foes[1].ground = hero.ground * 2.0 - foes[0].ground
	hero.target_point = foes[0].ground
	hero.press_skill(0)
	run._play(1.0)
	is_right = is_right and fired.is_empty()
	foes[0]._charm = Damage.CHARM_FULL - 1.0
	hero.links[&"stamp"].add(Links.find(&"love"))
	hero.skills[0].cooldown_left = 0.0
	hero.press_skill(0)
	run._play(1.0)
	is_right = is_right and fired.size() == 1 and foes[0].is_charmed()
	run._check("異常施放：剛開始恐慌、倒戈才放，再疊不算", is_right, str(fired))


## 每一招被觸發時，傷害都是自己放的六成，瞄準也不會被扯走。
func _check_strength() -> void:
	var told: Array[String] = []
	var is_right := true
	for id: StringName in [&"ticket", &"bell", &"stamp", &"teeth", &"shadow", &"whisper", &"alarm"]:
		var home := hero.ground
		var plain := run._use(String(id), [])
		var usual := plain.max_health - plain.health
		hero.place(home)
		var foe := _set_up(Story.LANTERN, &"on_hurt", id)[0]
		hero.triggers[0].pull(foe.ground)
		var way := -hero.look
		hero.look = way
		hero.aim = way
		run._play(5.0)
		var ratio := (foe.max_health - foe.health) / usual
		told.append("%s %.2f" % [id, ratio])
		is_right = is_right and absf(ratio - Damage.TRIGGER_POWER) < 0.03 and hero.look == way
		is_right = is_right and hero.aim == way and hero.state == TdPlayer.State.FREE
		hero.place(home)
	run._check("六招被觸發都是六成威力，不打斷動作", is_right, "、".join(told))


## 揮打、放招、閃避到一半觸發，動作照樣做完；最短間隔和輔助等級照算。
func _check_middle() -> void:
	var told: Array[String] = []
	var is_right := true
	for act: String in ["揮打", "放招", "閃避"]:
		_set_up(Story.LANTERN, &"on_hurt", &"stamp")
		if act == "揮打":
			hero.press_attack()
		elif act == "放招":
			hero.press_skill(0)
		else:
			hero.press_dodge()
		run._play(0.03)
		var state := hero.state
		var time := hero.state_time
		var way := hero.aim
		hero.triggers[0].pull(hero.target_point)
		run._play(STEP)
		var is_same := state != TdPlayer.State.FREE and hero.state == state and hero.aim == way
		is_right = is_right and is_same and hero.state_time > time and fired.size() == 1
		told.append("%s %s" % [act, is_same])
	var trigger := hero.triggers[0]
	trigger.skill.data = trigger.skill.data.duplicate() as SkillData
	trigger.skill.data.cooldown = 1.0
	is_right = is_right and is_equal_approx(trigger.rest(), Damage.TRIGGER_SHORTEST)
	hero.links[Story.LANTERN].scale = 1.2
	Trigger.arm(hero)
	is_right = is_right and is_equal_approx(hero.triggers[0].skill.cast_power, 0.72)
	run._check("動作到一半觸發也不會被打斷，間隔最短 0.5 秒", is_right, "、".join(told))


## 兩招互相指定，也不會一直放下去。接在被觸發那招的一般輔助有效。
func _check_loops() -> void:
	# 用八顆燈泡，爆擊率上限 75% 也一定爆得到。
	_set_up(&"teeth", &"on_crit", &"bell", 1, true)
	var back := SupportSet.new()
	back.add(Links.find(&"on_crit"), &"teeth")
	back.add(Links.find(&"again"))
	hero.links[&"bell"] = back
	Trigger.arm(hero)
	hero.press_skill(0)
	run._play(8.0)
	var is_right := fired == [&"bell", &"bell"] and hero.triggers.size() == 2
	run._check("觸發的招不會再觸發別人，接的連發照樣有效", is_right, str(fired))


## 附近沒有醒著的敵人就不放，冷卻也不會白白用掉。
func _check_far() -> void:
	var foe := _set_up(Story.LANTERN, &"on_hurt", &"stamp")[0]
	foe.state = TdEnemy.State.SLEEP
	_hurt(0.2)
	var is_right := fired.is_empty() and hero.triggers[0].is_ready()
	is_right = is_right and foe.state == TdEnemy.State.SLEEP and foe.health == foe.max_health
	foe.state = TdEnemy.State.APPROACH
	foe.add_charm(Damage.CHARM_FULL)
	run._play(0.1)
	# 倒戈的正在幫忙，也不打。
	is_right = is_right and foe.is_charmed() and fired.is_empty()
	foe._charm_left = 0.0
	run._play(0.1)
	is_right = is_right and fired.size() == 1
	hero.revive_at(hero.ground)
	is_right = is_right and hero.triggers[0].is_ready()
	run._check("沒人可打就不觸發，睡著和倒戈的都不打", is_right, str(fired))
