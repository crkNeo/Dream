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
## 輔助「連發重放」還要自動再放幾次。
var casts_left := 0
## 現在這次是自動再放的。
var is_echo := false
## 被輔助觸發的那一份：不停頓、威力打折、不能再觸發別人。
var is_triggered := false
var cast_power := 1.0

## 傳奇「過期的彩券」這一次抽到幾倍。
var _luck := 1.0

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


## 這一次要不要幫忙對準。自動觸發的本來就朝著敵人放。
func _is_helped() -> bool:
	return owner.has_aim_help and not is_triggered


## 按下去的那一刻。
func start() -> void:
	_luck = owner.keepsake.draw_luck()
	released = false
	_has_stopped = false
	var is_free := randf() < minf(owner.talents.total(&"free"), Damage.FREE_CAP)
	cooldown_left = 0.0 if owner.keepsake.count_cast() or is_free else cooldown()
	is_echo = false
	casts_left = links().extra_casts()
	begin()


## 做完一次之後要不要自動再放。
func again() -> bool:
	# 只看招式自己能不能放。夢的規則（忘記、燈光）在第一次就問過了，放到一半的讓它放完。
	if casts_left <= 0 or refusal() != "":
		return false
	casts_left -= 1
	is_echo = true
	_has_stopped = false
	begin()
	return true


## 這招接的輔助。
func links() -> SupportSet:
	return owner.links_of(data.id)


## 算進天賦之後的冷卻。
func cooldown() -> float:
	return data.cooldown * owner.talents.cooldown()


## 一次丟幾個。
func count() -> int:
	return data.count + int(owner.talents.total(&"count"))


## 範圍多大，單位是地面座標。
func reach() -> float:
	return data.radius * (1.0 + owner.talents.total(&"area")) * TdMap.TILE


## 每格呼叫一次，回傳這招是否結束。
func tick(delta: float) -> bool:
	var now := owner.state_time
	if now >= data.startup and now - delta < data.startup:
		released = true
		release()
		owner.tape.strike()
		owner.skill_released.emit(self)
	return now >= length()


## 真正放出來的那一刻。
func release() -> void:
	pass


## 收招階段可以用閃避取消。
func can_cancel() -> bool:
	return owner.state_time > data.startup


## 中途被打斷或換地圖。
func abort() -> void:
	pass


## 放一次的動作多長。自動再放的那次沒有收招，不然會佔掉揮打的時間，接了反而變弱。
func length() -> float:
	return data.startup + (0.0 if is_echo else data.recovery)


## 這招的動作還剩多久。
func time_left() -> float:
	return maxf(length() - owner.state_time, 0.0) + casts_left * length()


func progress() -> float:
	var now := owner.state_time
	if now < data.startup:
		return now / maxf(data.startup, 0.001) * 0.4
	return 0.42 + (now - data.startup) / maxf(data.recovery, 0.001) * 0.58


func pose() -> String:
	return data.action


## 一招只停頓一次。8 顆燈泡各停一次的話，整個遊戲會卡住。
func hitstop(seconds: float) -> float:
	if _has_stopped or is_triggered:
		return 0.0
	_has_stopped = true
	return seconds


## 玩家想放在哪裡。
func _wanted_spot() -> Vector2:
	return owner.target_point


## 游標指的位置。不超過施法距離，也不能隔著房子放。
func _aimed_spot() -> Vector2:
	var offset := (_wanted_spot() - owner.ground).limit_length(data.reach * TdMap.TILE)
	if owner.map == null:
		return owner.ground + offset
	for part: int in range(10, 0, -1):
		var found := owner.ground + offset * part * 0.1
		if owner.map.has_sight(owner.ground, found):
			return found
	return owner.ground


## 圓圈裡、沒有被房子擋住的敵人。
func _foes_around(at: Vector2) -> Array[TdActor]:
	var found: Array[TdActor] = []
	for actor: TdActor in owner.living_enemies():
		if actor.ground.distance_to(at) > reach() + actor.radius * 0.5:
			continue
		if owner.map == null or owner.map.has_sight(at, actor.ground):
			found.append(actor)
	return found


## 依技能數值算一次命中。more 是額外的「更多」。
## 飛出去或留在場上的要自己記住 boost：這招可能已經又放了一次，鞋子的加成不一樣了。
func make_hit(more: Array[float] = [], boost: float = stride) -> HitInfo:
	return make_hit_of(data.power, more, boost)


## 倍率另外給，第二下用。
func make_hit_of(
	power: float, more: Array[float] = [], boost: float = stride
) -> HitInfo:
	var hit := HitInfo.new()
	var strength: float = power * owner.powers.get(data.id, 1.0) * links().power()
	hit.increased = owner.talents.increase(data.style)
	hit.amount = Damage.base_amount(owner.weapon(), strength, hit.increased, more, cast_power)
	hit.amount *= (1.0 + boost) * _luck * owner.keepsake.glow_of(self)
	owner.talents.roll_crit(hit, data.crit_base, owner.tuning.crit_damage)
	hit.look = data.id
	hit.panic = data.panic
	hit.charm = data.charm * links().power() * cast_power
	hit.knockback = data.knockback
	Trigger.dress(self, hit)
	return hit
