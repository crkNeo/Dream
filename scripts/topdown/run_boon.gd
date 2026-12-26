class_name RunBoon
extends Resource
## 只在這一場有效的強化：加了什麼、當掉了什麼。醒了就沒有。

## 當掉的東西是負的，寫法和天賦不一樣。
const LESS: Dictionary[StringName, String] = {
	&"sleep": "睡意上限少 %s",
	&"tough": "受到的傷害多 %s%%",
	&"move": "走路慢 %s%%",
	&"speed": "出手慢 %s%%",
	&"cooldown": "技能冷卻多 %s%%",
}

@export var id := &""
@export var title := ""
@export var tint := Color.WHITE
## 正的是得到的，負的是當掉的。
@export var stats: Dictionary[StringName, float] = {}

## 借來的輔助，和接在哪一招上。
var support: SupportData
var skill: SkillData


## 借一顆輔助。
static func lend(gem: SupportData, to: SkillData, price: Dictionary[StringName, float]) -> RunBoon:
	var boon := RunBoon.new()
	boon.id = StringName("lend_" + gem.id)
	boon.title = "借一顆「%s」" % gem.title
	boon.tint = gem.tint
	boon.stats = price
	boon.support = gem
	boon.skill = to
	return boon


## 得到什麼，一條一行。
func gains(is_short := false) -> Array[String]:
	var lines: Array[String] = []
	if support != null:
		lines.append("接在「%s」上：%s" % [skill.title, support.brief])
	for stat: StringName in stats:
		if stats[stat] <= 0.0:
			continue
		# 爆擊率的完整寫法很長，這裡一律用短的。
		if is_short or stat == &"crit_rate":
			lines.append(TalentData.short_word(stat, stats[stat]))
		else:
			lines.append(TalentData.word(stat, stats[stat]))
	return lines


## 當掉什麼。
func pawned() -> Array[String]:
	var lines: Array[String] = []
	for stat: StringName in stats:
		if stats[stat] < 0.0:
			var most := -stats[stat] * (100.0 if "%%" in LESS[stat] else 1.0)
			lines.append(LESS[stat] % str(roundi(most)))
	return lines
