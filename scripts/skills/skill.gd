class_name Skill
extends RefCounted
## 裝在按鍵上的一招。基本款是「出手、放出、收招」，特殊的招再改寫裡面的步驟。

var data: SkillData
var owner: TdPlayer
var cooldown_left := 0.0
## 放出來了沒。還沒放出來就被打斷，只罰一小段冷卻。
var released := false
## 夜班鞋給這一招的加成，出手時記下來，飛出去的也吃得到。
var stride := 0.0

var _has_stopped := false


static func create(from: SkillData, player: TdPlayer) -> Skill:
	var skill := from.behavior.new() as Skill
	skill.data = from
	skill.owner = player
	return skill


## 現在能不能放。回傳空字串代表可以，否則是要給玩家看的理由。
func refusal() -> String:
	return ""


func begin() -> void:
	owner.aim = owner.look


## 按下去的那一刻。
func start() -> void:
	released = false
	_has_stopped = false
	cooldown_left = data.cooldown
	begin()


## 每格呼叫一次，回傳這招是否結束。
func tick(delta: float) -> bool:
	var now := owner.state_time
	if now >= data.startup and now - delta < data.startup:
		released = true
		release()
		owner.skill_released.emit(self)
	return now >= data.startup + data.recovery


## 真正放出來的那一刻。
func release() -> void:
	pass


## 收招階段可以用閃避取消。
func can_cancel() -> bool:
	return owner.state_time > data.startup


## 中途被打斷或換地圖。
func abort() -> void:
	pass


## 這招的動作還剩多久。
func time_left() -> float:
	return maxf(data.startup + data.recovery - owner.state_time, 0.0)


func progress() -> float:
	var now := owner.state_time
	if now < data.startup:
		return now / maxf(data.startup, 0.001) * 0.4
	return 0.42 + (now - data.startup) / maxf(data.recovery, 0.001) * 0.58


func pose() -> String:
	return data.action


## 一招只停頓一次。8 顆牙各停一次的話，整個遊戲會卡住。
func hitstop(seconds: float) -> float:
	if _has_stopped:
		return 0.0
	_has_stopped = true
	return seconds


## 依技能數值算一次命中。more 是額外的「更多」。
func make_hit(more: Array[float] = []) -> HitInfo:
	var hit := HitInfo.new()
	hit.is_crit = randf() < Damage.crit_chance(data.crit_base)
	hit.amount = Damage.base_amount(owner.tuning.weapon_damage, data.power, 0.0, more)
	hit.amount *= 1.0 + stride
	if hit.is_crit:
		hit.amount *= owner.tuning.crit_damage
	hit.panic = data.panic
	hit.charm = data.charm
	hit.knockback = data.knockback
	return hit
