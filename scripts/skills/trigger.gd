class_name Trigger
extends RefCounted
## 觸發輔助：主技能達成條件時，另一招自己放出來。被觸發的不能再觸發別人。

const CRIT := &"crit"
const HURT := &"hurt"
const KILL := &"kill"
const DODGE := &"dodge"
const AIL := &"ail"
## 被觸發的那招接了「連發重放」，隔多久補第二次。
const ECHO_GAP := 0.2

var support: SupportData
## 會自己放出來的那一招，和按鍵上的分開算冷卻。
var skill: Skill

## 從上次觸發到現在失去多少睡意。
var _lost := 0.0
## 要朝哪裡放。等這一格算完再放，不然會插進正在算的命中裡。
var _spot := Vector2.INF
var _echoes := 0
var _echo_left := 0.0


## 照接好的輔助裝起來。換了輔助要重新呼叫。
static func arm(player: TdPlayer) -> void:
	player.triggers.clear()
	for id: StringName in player.links:
		var links := player.links[id]
		links.trigger = null
		var data := Links.skill_of(links.aims)
		for held: SupportData in links.all:
			if held.trigger == &"" or data == null:
				continue
			var made := Trigger.new()
			made.support = held
			made.skill = Skill.create(data, player)
			made.skill.is_triggered = true
			made.skill.cast_power = Damage.TRIGGER_POWER * links.scale
			links.trigger = made
			player.triggers.append(made)


## 這一招現在為什麼不能放，空字串代表可以。按下去和自動觸發都看這裡，連夢的規則一起算。
static func why_not(what: Skill) -> String:
	if what.owner.is_lit:
		return "燈太亮了"
	return "想不起來" if what == what.owner.forgotten else what.refusal()


## 所有技能的傷害都會經過這裡：加上接的輔助，燈暗了就變弱。被觸發的不能再觸發別人。
static func dress(from: Skill, hit: HitInfo) -> void:
	var light := lerpf(Damage.DARK_POWER, 1.0, from.owner.glow)
	hit.amount *= light
	hit.charm *= light
	from.links().put_on(hit, from.owner.tuning.weapon_damage)
	if from.is_triggered:
		hit.trigger = null
		hit.cast_by = from


## 打之前先記下敵人有沒有恐慌、有沒有著迷。
static func ails_of(actor: TdActor) -> Vector2i:
	var enemy := actor as TdEnemy
	if enemy == null:
		return Vector2i.ZERO
	return Vector2i(int(enemy.panic_count() > 0), int(enemy.is_in_love()))


## 打中之後，看有沒有達成條件。
static func notice(actor: TdActor, hit: HitInfo, before: Vector2i) -> void:
	if hit.trigger == null:
		return
	match hit.trigger.support.trigger:
		CRIT:
			if hit.is_crit:
				hit.trigger.pull(actor.ground)
		AIL:
			var now := ails_of(actor)
			if actor.is_alive() and (now.x > before.x or now.y > before.y):
				hit.trigger.pull(actor.ground)


## 主技能打中的敵人，一段時間內倒下都算它打倒的。
## 自己放出來的那招打到就不算，才不會自己接自己。
static func mark(enemy: TdEnemy, hit: HitInfo) -> void:
	if enemy.hunter != null and enemy.hunter.skill == hit.cast_by:
		enemy.hunter = null
	elif hit.trigger != null and hit.trigger.support.trigger == KILL:
		enemy.hunter = hit.trigger
		enemy.hunter_left = Damage.TRIGGER_MARK


func is_ready() -> bool:
	return skill.cooldown_left <= 0.0 and _spot == Vector2.INF


func pull(at: Vector2) -> void:
	if is_ready():
		_spot = at


func lose(amount: float) -> void:
	if support.trigger == HURT:
		_lost += amount


func reset() -> void:
	skill.cooldown_left = 0.0
	_lost = 0.0
	_spot = Vector2.INF
	_echoes = 0


func tick(delta: float) -> void:
	skill.cooldown_left = maxf(skill.cooldown_left - delta, 0.0)
	var need := skill.owner.max_health * Damage.TRIGGER_HURT
	# 真的放出來才扣，附近沒人時先記著。
	if _lost >= need and is_ready() and _fire(skill.owner.ground):
		_lost -= need
	if _echoes > 0:
		_echo_left -= delta
		if _echo_left <= 0.0:
			_echoes -= 1
			_echo_left = ECHO_GAP
			_cast(skill.owner.ground, true)
	if _spot == Vector2.INF:
		return
	var at := _spot
	_spot = Vector2.INF
	_fire(at)


func _fire(at: Vector2) -> bool:
	if not _cast(at, false):
		return false
	skill.cooldown_left = rest()
	_echoes = skill.links().extra_casts()
	_echo_left = ECHO_GAP
	return true


## 觸發一次要等多久。
func rest() -> float:
	return maxf(skill.cooldown() * Damage.TRIGGER_COOLDOWN, Damage.TRIGGER_SHORTEST)


## 朝離 at 最近的敵人放。沒人可打就不放，不浪費冷卻。
func _cast(at: Vector2, is_echo: bool) -> bool:
	var player := skill.owner
	var target := _find(at)
	if target == null:
		return false
	# 借用主角的瞄準，放完還回去，玩家的方向才不會被扯走。
	var kept: Array[Vector2] = [player.aim, player.look, player.target_point]
	var way := (target.ground - player.ground).normalized()
	player.look = way if way != Vector2.ZERO else player.look
	player.target_point = target.ground
	var can_cast := (skill.refusal() if is_echo else why_not(skill)) == ""
	if can_cast:
		skill.is_echo = is_echo
		skill.stride = 0.0
		skill.begin()
		skill.release()
		player.skill_released.emit(skill)
	player.aim = kept[0]
	player.look = kept[1]
	player.target_point = kept[2]
	return can_cast


## 還在睡的不算，免得吵醒還沒遇到的。倒戈的正在幫忙，也不打。
func _find(at: Vector2) -> TdEnemy:
	var player := skill.owner
	# 鈴只震得到身邊的，敵人不夠近就先不響。
	var reach := skill.reach() if skill is SkillBell else skill.data.reach * TdMap.TILE
	var best: TdEnemy = null
	var best_rank := INF
	for actor: TdActor in player.living_enemies():
		var enemy := actor as TdEnemy
		if enemy == null or enemy.state == TdEnemy.State.SLEEP or enemy.is_charmed():
			continue
		if enemy.ground.distance_to(player.ground) > reach + enemy.radius * 0.5:
			continue
		var rank := enemy.ground.distance_to(at)
		if rank < best_rank and (
			player.map == null or player.map.has_sight(player.ground, enemy.ground)
		):
			best = enemy
			best_rank = rank
	return best
