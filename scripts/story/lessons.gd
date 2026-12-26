class_name Lessons
extends RefCounted
## 錯過的技能在改造台用錢學。收押的不用買，夢放在架上就會。

## 沒有主線會教的技能，打完第幾階之後買得到。價錢也照那一階算。
const WILD: Dictionary[StringName, int] = {&"shadow": 3}


## 遇過的技能：那位客人的夢處理完，或打得夠深。
static func known() -> Array[StringName]:
	var found: Array[StringName] = []
	for who: StringName in Commission.MAINS:
		if Story.fate_of(who) >= 0 and Commission.skill_of(who) != &"":
			found.append(Commission.skill_of(who))
	for id: StringName in WILD:
		if Story.depth >= WILD[id]:
			found.append(id)
	return found


## 遇過，但是手上沒有的，才買得到。舊存檔正在做的單裡有那一招，就等它做完。
static func missing() -> Array[StringName]:
	return known().filter(func(id: StringName) -> bool: return state_of(id) == "")


## 不用買的理由，空的就是要買。
static func state_of(id: StringName) -> String:
	if id in Story.learned:
		return "學會了"
	var teaches := func(record: DreamRecord) -> bool:
		return Links.taught(record.client_id, record.gift) == id
	if Story.kept().any(teaches):
		return "在架上"
	if Shelf.stored().any(teaches):
		return "在庫房"
	return "在手上的單裡" if Story.job != null and Story.job.gift == id else ""


## 放下燈的客人全都記得，願意說那一招怎麼來的，所以半價，沒有期限。烙印後才還的已經忘了。
static func is_half(id: StringName) -> bool:
	return Story.records.any(
		func(record: DreamRecord) -> bool:
			var is_back := record.fate == DreamRecord.Fate.RETURNED and not record.is_left
			return is_back and Commission.skill_of(record.client_id) == id
	)


## 照清除那位客人的錢算，清除拿到的錢才不會剛好買回同一招。
static func price_of(id: StringName, half: bool) -> int:
	var job := Commission.new()
	job.is_main = true
	job.tier = WILD.get(id, 1)
	for who: StringName in Commission.MAINS:
		if Commission.skill_of(who) == id:
			job.tier = Commission.main(who).tier
	var rules := Story.UPGRADES
	return roundi(job.pay() * rules.learn_rate * (rules.half_rate if half else 1.0))


## 花錢學起來，之後一直都會，不佔架子。
static func learn(id: StringName) -> bool:
	var price := price_of(id, is_half(id))
	if id not in missing() or Story.money < price:
		return false
	Story.money -= price
	Story.learned.append(id)
	Story.save()
	return true


## 存檔讀回來是字串，看不懂的和重複的丟掉。
static func tidy() -> void:
	var good: Array[StringName] = []
	for entry: Variant in Story.learned:
		var id := StringName(str(entry))
		if Links.skill_of(id) != null and id not in Links.BASICS and id not in good:
			good.append(id)
	Story.learned = good
