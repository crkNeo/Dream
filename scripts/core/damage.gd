class_name Damage
extends RefCounted
## GDD「傷害與能力」的公式。所有傷害都從這裡算，避免各技能各算各的。

const MAX_CRIT_CHANCE := 0.75
const AUTO_POWER := 0.7
const TRIGGER_POWER := 0.6
## 恐慌：每層每秒造成該次傷害的 12%，持續 4 秒，最多 10 層。
const PANIC_RATE := 0.12
const PANIC_TIME := 4.0
const PANIC_MAX := 10
## 著迷：累積到 100 就倒戈 3 秒，每次觸發後門檻加 25。
const CHARM_FULL := 100.0
const CHARM_STEP := 25.0
const CHARM_TIME := 3.0
## 倒戈的敵人打同伴一下，是武器基礎的幾倍。
const TRAITOR_POWER := 1.5
## 守門的不會倒戈，改成停手並打自己。
const SWOON_TIME := 1.5
const SWOON_POWER := 2.0
## 夜班鞋：每走一格，下一擊增加多少，最多多少。
const STRIDE_STEP := 0.06
const STRIDE_MAX := 0.6


## 武器基礎 × 技能倍率 ×（1 + 增加總和）× 各個更多 × 自動或觸發係數 × 敵人承受。
static func base_amount(
	weapon: float,
	multiplier: float,
	increased: float = 0.0,
	more: Array[float] = [],
	cast_power: float = 1.0,
	taken: float = 1.0
) -> float:
	var amount := weapon * multiplier * (1.0 + increased) * cast_power * taken
	for bonus: float in more:
		amount *= 1.0 + bonus
	return amount


static func add_stride(now: float, tiles: float) -> float:
	return minf(now + tiles * STRIDE_STEP, STRIDE_MAX)


static func crit_chance(skill_base: float, increased: float = 0.0) -> float:
	return clampf(skill_base * (1.0 + increased), 0.0, MAX_CRIT_CHANCE)
