class_name Talents
extends RefCounted
## 點過哪些天賦，加起來有多少效果。沒用掉的點數在 Story.talent_points。

const TREE := preload("res://data/talents.tres")
## 對應 SkillData.Style。
const STYLES: Array[StringName] = [&"melee", &"spell", &"ranged"]

var taken: Array[StringName] = []

## 暫時多出來的「增加」，例如閃避反擊。
var rush := 0.0

var _sums: Dictionary[StringName, float] = {}


## 直接指定點了哪些，不看點數和順序。
func learn(ids: Array[StringName]) -> void:
	taken.assign(ids)
	_sums.clear()
	for id: StringName in taken:
		var stats := TREE.find(id).stats
		for stat: StringName in stats:
			_sums[stat] = total(stat) + stats[stat]


## 進夢時把裝備的數值加進來，夢裡的強化再往上加。回傳新的一份，帳本上的不會跟著變。
func with(extra: Dictionary[StringName, float]) -> Talents:
	var found := Talents.new()
	found.taken = taken.duplicate()
	found._sums = _sums.duplicate()
	for stat: StringName in extra:
		found._sums[stat] = found.total(stat) + extra[stat]
	return found


## 某個數值總共加多少。
func total(stat: StringName) -> float:
	return _sums.get(stat, 0.0)


## 給畫面列總和用。
func totals() -> Dictionary[StringName, float]:
	return _sums


# ---- 點天賦 ----


## 走到這個節點，路上還要點哪些，包含它自己。點過的回傳空的。
func path_to(id: StringName) -> Array[StringName]:
	var path: Array[StringName] = []
	if id in taken:
		return path
	var came: Dictionary[StringName, StringName] = {id: id}
	var queue: Array[StringName] = [id]
	while not queue.is_empty():
		var now: StringName = queue.pop_front()
		if now == TalentTree.START or now in taken:
			while now != id:
				now = came[now]
				path.append(now)
			return path
		for next: StringName in TREE.near(now):
			if not came.has(next):
				came[next] = now
				queue.append(next)
	return path


## 一次把路上的都點完，和 PoE 一樣。
func take(id: StringName) -> bool:
	var path := path_to(id)
	if path.is_empty() or path.size() > Story.talent_points:
		return false
	Story.talent_points -= path.size()
	learn(taken + path)
	Story.save()
	return true


## 花錢洗點，點數全部退回來。
func wash() -> bool:
	if taken.is_empty() or Story.money < TREE.wash_cost:
		return false
	Story.money -= TREE.wash_cost
	Story.talent_points += taken.size()
	learn([])
	Story.save()
	return true


## 做完一張委託拿幾點：每張 1 點，清除主線再多 1 點，拿滿就沒有了。
func gain(is_main: bool, fate: DreamRecord.Fate) -> int:
	var found := 2 if is_main and fate == DreamRecord.Fate.CLEARED else 1
	return clampi(TREE.cap - Story.talent_points - taken.size(), 0, found)


## 讀存檔。節點之後改掉或斷了路，就把點數退回來。
func restore(ids: Array) -> void:
	var good: Array[StringName] = []
	var queue: Array[StringName] = [TalentTree.START]
	while not queue.is_empty():
		for next: StringName in TREE.near(queue.pop_back()):
			if String(next) in ids and next not in good:
				good.append(next)
				queue.append(next)
	Story.talent_points += ids.size() - good.size()
	learn(good)


# ---- 戰鬥裡的效果 ----


func sleep() -> float:
	return total(&"sleep") + total(&"brave") * Damage.BRAVE_SLEEP


func speed() -> float:
	return 1.0 + total(&"speed") + total(&"calm") * Damage.CALM_SPEED


## 直接傷害的「增加」，全部先相加。
func increase(style: SkillData.Style) -> float:
	var brave := total(&"brave") * Damage.BRAVE_DAMAGE
	return total(&"damage") + brave + total(STYLES[style]) + rush


## 冷卻乘多少。最多少一半。
func cooldown() -> float:
	return 1.0 - minf(total(&"cooldown"), Damage.COOLDOWN_CAP)


## 受到的傷害乘多少。最多少六成。
func taken_damage() -> float:
	return 1.0 - minf(total(&"tough"), Damage.TOUGH_CAP)


func panic_power() -> float:
	var increased := total(&"fear_damage") + total(&"vision") * Damage.VISION_EFFECT
	return (1.0 + increased) * (1.0 + total(&"vicious"))


## 決定這一下有沒有爆擊。
func roll_crit(hit: HitInfo, base: float, crit_damage: float) -> void:
	if total(&"vicious") <= 0.0:
		hit.is_crit = randf() < Damage.crit_chance(base, total(&"crit_rate"))
	if hit.is_crit:
		hit.amount *= crit_damage + total(&"crit_damage") + total(&"foretold")
	elif total(&"foretold") > 0.0:
		hit.amount *= Damage.KEYSTONE_LESS


## 「任何攻擊」都算的天賦。is_repeat：3 秒內打過同一個敵人。
## share：持續傷害一秒跳好幾次，機率要照比例分。
func add_to(hit: HitInfo, is_repeat: bool, weapon: float, share: float) -> void:
	if is_repeat:
		# 和其他的「增加」相加，不是相乘。
		hit.amount *= (1.0 + hit.increased + total(&"repeat")) / (1.0 + hit.increased)
		hit.amount *= 1.0 + total(&"endless")
	elif total(&"endless") > 0.0:
		hit.amount *= Damage.KEYSTONE_LESS
	if total(&"beloved") > 0.0:
		hit.amount *= Damage.KEYSTONE_LESS
	hit.panic += int(randf() < total(&"fear") * share)
	hit.panic_power = panic_power()
	if total(&"dull") > 0.0:
		# 傳奇「不太亮的手電筒」：只有直接傷害變少，恐慌照原本的算。
		hit.amount *= 1.0 - total(&"dull")
		hit.panic_power /= 1.0 - total(&"dull")
	hit.panic_extra = total(&"fear_time")
	# 照傷害算，一次丟很多下的技能才不會特別快。
	hit.charm += total(&"desire") * hit.amount / weapon
	hit.charm *= 1.0 + total(&"vision") * Damage.VISION_EFFECT
	hit.charm *= 1.0 + total(&"beloved")
	hit.charm_extra = total(&"desire_time")
