extends RefCounted
## 檢查和錄影自己決定主角裝哪些技能，不受場景的開場技能影響。

## 用在恐懼、慾望的舊檢查：0 燈泡、1 黑影、2 追擊，Tab 換耳語。
const DREAM: Array[String] = ["teeth", "shadow", "chase"]
const DREAM_SPARE: Array[String] = ["whisper"]
## 開場的三招。
const PAWN: Array[String] = ["ticket", "bell", "stamp"]


## can_crit 設成否，傷害才算得準。
static func wear(
	player: TdPlayer, names: Array[String], spare: Array[String] = [], can_crit := true
) -> void:
	player.casting = null
	player.skills = _make(player, names, can_crit)
	player.spare = _make(player, spare, can_crit)


static func _make(player: TdPlayer, names: Array[String], can_crit: bool) -> Array[Skill]:
	var made: Array[Skill] = []
	for title: String in names:
		var data := (load("res://data/skills/%s.tres" % title) as SkillData).duplicate() as SkillData
		if not can_crit:
			data.crit_base = 0.0
		made.append(Skill.create(data, player))
	return made
