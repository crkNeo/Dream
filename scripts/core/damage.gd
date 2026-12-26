class_name Damage
extends RefCounted
## GDD「傷害與能力」的公式。所有傷害都從這裡算，避免各技能各算各的。

const MAX_CRIT_CHANCE := 0.75
const AUTO_POWER := 0.7
const TRIGGER_POWER := 0.6
## 夢的規則「越來越暗」：最暗時技能剩幾成威力，揮打打中一次亮回多少。
const DARK_POWER := 0.6
const GLOW_BACK := 0.25
## 被觸發的招，冷卻是原本的幾成，最短幾秒。
const TRIGGER_COOLDOWN := 0.3
const TRIGGER_SHORTEST := 0.5
## 受傷施放：失去幾成睡意觸發一次。
const TRIGGER_HURT := 0.15
## 擊倒施放：主技能打中後多久內倒下，還算它打倒的。
const TRIGGER_MARK := 4.0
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
## 恍神完多久內不再累積，不然王會一直停手。
const SWOON_REST := 10.0
## 天賦「越打越順」：隔多久內算重複打中。
const REPEAT_TIME := 3.0
## 天賦「清醒夢」：睡意最多恢復到幾成。
const LUCID_CAP := 0.7
## 有代價的核心天賦：另一邊的傷害剩多少。
const KEYSTONE_LESS := 0.7
## 每點能力給多少。起始各 10 點已經算在基本數值裡，這裡只算多出來的。
const BRAVE_DAMAGE := 0.004
const BRAVE_SLEEP := 2.0
const VISION_EFFECT := 0.005
const CALM_SPEED := 0.002
## 冷卻最多少一半，減傷最多六成。
const COOLDOWN_CAP := 0.5
const TOUGH_CAP := 0.6
## 裝備的機率加起來最多多少。
const BLAST_CAP := 0.5
const FREE_CAP := 0.4
## 裝備「輔助等級」：每級讓接上的輔助效果多幾成。
const SUPPORT_STEP := 0.2
## 裝備「閃避後傷害增加」維持多久。
const RIPOSTE_TIME := 3.0
## 傳奇「沒剪過的車票」回到幾秒前時，至少剩幾成體力、多久不會受傷。
const COME_BACK := 0.4
const COME_BACK_TIME := 1.5
## 裝備「受傷時震開敵人」推多遠、多用力。
const SHOCK_REACH := 80.0
const SHOCK_PUSH := 260.0
## 撿到的夜班鞋：影子擋過一次，隔多久才會再來。
const SHADE_REST := 30.0
## 送的手電筒：照得到多遠，兩格。
const NEAR_REACH := 64.0
## 送的黃傘：閃避後撐多久。
const COVER_TIME := 3.0
## 送的外套：剩下的分幾秒扣完，揮打打中一次少扣幾成。
const BEAR_TIME := 4.0
const BEAR_EASE := 0.25
## 撿到的車票：每幾次揮打，昨天的你出手一次。
const AGAIN_EVERY := 4
## 薰衣草：睡意剩幾成以上算睡得飽；多久沒受傷才開始恢復。
const FRESH_LINE := 0.8
const REST_AFTER := 4.0
## 彩券最差少幾成。
const GAMBLE_LOSS := 0.45
## 燈泡多久亮一次、亮的那一招算多久；站著不動多久才算站穩。
const CHARGE_REST := 7.0
const CHARGE_LAST := 1.2
const STEADY_AFTER := 1.0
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
