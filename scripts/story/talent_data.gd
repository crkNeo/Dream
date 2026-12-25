class_name TalentData
extends Resource
## 天賦樹上的一個節點。只影響全域或某個方向，不綁單一技能。
## 由 tools/make_talents.py 產生。

## 過路的小點、有名字的中點、改變規則的核心。
enum Kind { SMALL, NOTABLE, KEYSTONE }

## 每個數值怎麼寫給玩家看。帶 %% 的是比例，畫面上乘 100。
const LABELS: Dictionary[StringName, String] = {
	&"brave": "膽量加 %d（直接傷害增加 %s%%、睡意上限加 %d）",
	&"vision": "想像加 %d（恐慌傷害和著迷增加 %s%%）",
	&"calm": "定力加 %d（出手速度增加 %s%%）",
	&"damage": "直接傷害增加 %s%%",
	&"melee": "近戰傷害增加 %s%%",
	&"spell": "法術傷害增加 %s%%",
	&"ranged": "遠攻傷害增加 %s%%",
	&"crit_rate": "爆擊率增加 %s%%（基礎 7%% 時多 %s%%）",
	&"crit_damage": "爆擊傷害加 %s%%",
	&"speed": "出手速度增加 %s%%",
	&"cooldown": "技能冷卻少 %s%%",
	&"repeat": "3 秒內重複打中同一個敵人，傷害增加 %s%%",
	&"sleep": "睡意上限加 %d",
	&"tough": "受到的傷害少 %s%%",
	&"dodge": "閃避冷卻少 %s%%",
	&"move": "移動速度增加 %s%%",
	&"fear": "任何攻擊有 %s%% 機率疊 1 層恐慌",
	&"fear_damage": "恐慌傷害增加 %s%%",
	&"fear_time": "恐慌多 %s 秒",
	&"desire": "每造成 100%% 武器傷害，累積 %d 著迷",
	&"desire_time": "倒戈多 %s 秒",
	&"vicious": "恐慌傷害更多 %s%%。不再造成爆擊",
	&"endless": "重複打中的傷害更多 %s%%。沒有重複打中的傷害少 30%%",
	&"foretold": "爆擊傷害加 %s%%。沒有爆擊的傷害少 30%%",
	&"lucid": "睡意越低，造成的傷害越高，最多更多 %s%%。不能恢復超過 70%% 睡意",
	&"beloved": "累積的著迷更多 %s%%。自己的直接傷害少 30%%",
}

## 左邊總和用的短名稱。核心不在這裡，直接列名字。
const SHORT: Dictionary[StringName, String] = {
	&"brave": "膽量 +%s",
	&"vision": "想像 +%s",
	&"calm": "定力 +%s",
	&"damage": "直接傷害 +%s%%",
	&"melee": "近戰傷害 +%s%%",
	&"spell": "法術傷害 +%s%%",
	&"ranged": "遠攻傷害 +%s%%",
	&"crit_rate": "爆擊率 +%s%%",
	&"crit_damage": "爆擊傷害 +%s%%",
	&"speed": "出手速度 +%s%%",
	&"cooldown": "技能冷卻 -%s%%",
	&"repeat": "重複打中 +%s%%",
	&"sleep": "睡意上限 +%s",
	&"tough": "受到傷害 -%s%%",
	&"dodge": "閃避冷卻 -%s%%",
	&"move": "移動速度 +%s%%",
	&"fear": "疊恐慌 %s%%",
	&"fear_damage": "恐慌傷害 +%s%%",
	&"fear_time": "恐慌 +%s 秒",
	&"desire": "著迷 +%s",
	&"desire_time": "倒戈 +%s 秒",
}

@export var id := &""
@export var title := ""
@export var element := SkillData.Element.FEAR
@export var kind := Kind.SMALL
## 影響哪些數值、各加多少。
@export var stats: Dictionary[StringName, float] = {}
## 離中間多遠。
@export var at := Vector2.ZERO
## 連到哪些節點，start 是中間。只寫單邊，兩邊都走得通。
@export var links: Array[StringName] = []


## 說明直接從數值產生，才不會改了數字忘了改字。
func summary() -> String:
	var lines: Array[String] = []
	for stat: StringName in stats:
		lines.append(TalentData.word(stat, stats[stat]))
	return "　".join(lines)


static func word(stat: StringName, value: float) -> String:
	var label := LABELS[stat]
	match stat:
		&"brave":
			var more := Damage.BRAVE_DAMAGE * value * 100.0
			return label % [value, _num(more), value * Damage.BRAVE_SLEEP]
		&"vision":
			return label % [value, _num(Damage.VISION_EFFECT * value * 100.0)]
		&"crit_rate":
			return label % [_num(value * 100.0), _num(value * 7.0)]
		&"calm":
			return label % [value, _num(Damage.CALM_SPEED * value * 100.0)]
	if "%d" in label:
		return label % value
	return label % _num(value * (1.0 if "秒" in label.right(2) else 100.0))


static func short_word(stat: StringName, value: float) -> String:
	return SHORT[stat] % _num(value * (100.0 if "%%" in SHORT[stat] else 1.0))


## 8.0 寫成 8，7.5 還是 7.5。
static func _num(value: float) -> String:
	return str(snappedf(value, 0.1)).trim_suffix(".0")
