class_name Links
extends RefCounted
## 架子上的技能裝在哪個按鍵、輔助接在哪一招。都是收押的夢，記在 DreamRecord 裡。

const MOST := 2
const ALL: Array[SupportData] = [
	preload("res://data/supports/again.tres"),
	preload("res://data/supports/fear.tres"),
	preload("res://data/supports/love.tres"),
	preload("res://data/supports/burst.tres"),
	preload("res://data/supports/on_crit.tres"),
	preload("res://data/supports/on_hurt.tres"),
	preload("res://data/supports/on_kill.tres"),
	preload("res://data/supports/on_dodge.tres"),
	preload("res://data/supports/on_ail.tres"),
]
const SKILLS: Array[SkillData] = [
	preload("res://data/skills/ticket.tres"),
	preload("res://data/skills/bell.tres"),
	preload("res://data/skills/stamp.tres"),
	preload("res://data/skills/chase.tres"),
	preload("res://data/skills/teeth.tres"),
	preload("res://data/skills/shadow.tres"),
	preload("res://data/skills/whisper.tres"),
	preload("res://data/skills/alarm.tres"),
]
## 一直都會的三招，也是一開始右鍵、Q、E 上裝的。
const BASICS: Array[StringName] = [&"ticket", &"bell", &"stamp"]
## 沒有主線會教的技能，打完第幾階之後散客會夢到。
const WILD: Dictionary[StringName, int] = {&"shadow": 3}


static func find(id: StringName) -> SupportData:
	for support: SupportData in ALL:
		if support.id == id:
			return support
	return null


## 這個夢收押後會學到哪一招，不是技能就是空的。
static func taught(who: StringName, gift: StringName) -> StringName:
	var own := Commission.skill_of(who)
	if own != &"":
		return own
	return gift if skill_of(gift) != null else &""


static func _teaches(record: DreamRecord, id: StringName) -> bool:
	return taught(record.client_id, record.gift) == id


## 夢放在架上，才會那一招。基礎技能一直都會。
static func has_skill(id: StringName) -> bool:
	return id in BASICS or Story.kept().any(_teaches.bind(id))


## 錯過的技能：那位客人的夢處理完了，手上卻沒有這一招，也不在正要做的單裡。散客會夢到同樣的事。
static func missing() -> Array[StringName]:
	var found: Array[StringName] = []
	for who: StringName in Commission.MAINS:
		if Story.fate_of(who) >= 0:
			found.append(Commission.skill_of(who))
	for id: StringName in WILD:
		if Story.depth >= WILD[id]:
			found.append(id)
	var held := Story.kept() + Shelf.stored()
	var doing: StringName = &"" if Story.job == null else Story.job.gift
	return found.filter(
		func(id: StringName) -> bool: return id != doing and not held.any(_teaches.bind(id))
	)


## 進夢時右鍵、Q、E 各是哪一招。
static func loadout() -> Array[SkillData]:
	var found: Array[SkillData] = []
	for id: StringName in Story.equipped:
		found.append(skill_of(id))
	return found


## 把一招裝到某個按鍵。本來裝在別的按鍵上，兩個就對調。
static func equip(id: StringName, key: int) -> void:
	var was := Story.equipped.find(id)
	if was >= 0:
		Story.equipped[was] = Story.equipped[key]
	Story.equipped[key] = id
	# 裝上按鍵的招不能再被觸發，指定它的那顆要拆下來。
	tidy()
	Story.save()


## 已經不會的、重複的、看不懂的，換回還沒裝上的基礎技能。
static func _tidy_keys() -> void:
	var fixed: Array[StringName] = []
	for key: int in BASICS.size():
		var id := StringName(str(Story.equipped[key])) if key < Story.equipped.size() else &""
		fixed.append(id if has_skill(id) and skill_of(id) != null and id not in fixed else &"")
	for key: int in fixed.size():
		if fixed[key] == &"":
			fixed[key] = BASICS.filter(func(id: StringName) -> bool: return id not in fixed)[0]
	Story.equipped = fixed


## 現在有哪些招可以接，揮打排第一。
static func skills() -> Array[StringName]:
	var found: Array[StringName] = [Story.LANTERN]
	for data: SkillData in SKILLS:
		if has_skill(data.id):
			found.append(data.id)
	return found


static func title_of(id: StringName) -> String:
	var data := skill_of(id)
	return "提燈揮打" if data == null else data.title


## 找不到就是揮打，回傳空的。
static func skill_of(id: StringName) -> SkillData:
	for data: SkillData in SKILLS:
		if data.id == id:
			return data
	return null


## 架子上抽得出輔助的夢。
static func gems() -> Array[DreamRecord]:
	var found: Array[DreamRecord] = []
	for record: DreamRecord in Story.kept():
		if find(record.gift) != null:
			found.append(record)
	return found


static func on(skill: StringName) -> Array[DreamRecord]:
	var found: Array[DreamRecord] = []
	for gem: DreamRecord in gems():
		if gem.linked == skill:
			found.append(gem)
	return found


## 不能接的理由，空的就是可以。
static func refusal(gem: DreamRecord, skill: StringName) -> String:
	if skill not in skills():
		return "還沒有這一招"
	var others := on(skill).filter(func(other: DreamRecord) -> bool: return other != gem)
	for other: DreamRecord in others:
		if other.gift == gem.gift:
			return "這招已經接了一樣的"
	if others.size() >= MOST:
		return "這招接滿 %d 顆了" % MOST
	return _trigger_refusal(gem, skill) if is_trigger(gem) else ""


static func is_trigger(gem: DreamRecord) -> bool:
	var support := find(gem.gift)
	return support != null and support.trigger != &""


static func _trigger_refusal(gem: DreamRecord, skill: StringName) -> String:
	if on(skill).any(func(other: DreamRecord) -> bool: return other != gem and is_trigger(other)):
		return "一招只能接一顆觸發"
	if aimed_by(skill) not in [null, gem]:
		return "這招是被觸發的，不能再觸發別人"
	# 接在沒在用的招上，等於白拿一個輔助格。
	if skill != Story.LANTERN and skill not in Story.equipped:
		return "要先把這招裝到按鍵上"
	var data := skill_of(skill)
	if find(gem.gift).trigger == Trigger.CRIT and data != null and data.crit_base <= 0.0:
		return "這招不會爆擊"
	if targets_of(gem, skill).is_empty():
		return "沒有招可以觸發，要留一招不裝在按鍵上"
	return ""


## 哪一顆觸發輔助指定了這一招。
static func aimed_by(skill: StringName) -> DreamRecord:
	for gem: DreamRecord in gems():
		if gem.linked != &"" and gem.aims == skill:
			return gem
	return null


## 接在 main 上的話，可以指定哪些招：會的、沒裝在按鍵上、還沒被別人指定、自己也不觸發別人。
static func targets_of(gem: DreamRecord, main: StringName) -> Array[StringName]:
	return skills().filter(
		func(id: StringName) -> bool:
			var data := skill_of(id)
			if data == null or not data.can_be_triggered or id == main or id in Story.equipped:
				return false
			var other := aimed_by(id)
			var is_free := other == null or other == gem
			return is_free and not on(id).any(
				func(held: DreamRecord) -> bool: return held != gem and is_trigger(held)
			)
	)


## 接上去。本來就接在這招的話就拆下來。觸發輔助還要說放哪一招。
static func toggle(gem: DreamRecord, skill: StringName, aims: StringName = &"") -> bool:
	if gem.linked == skill and (aims == &"" or aims == gem.aims):
		gem.linked = &""
		gem.aims = &""
	elif not _hook(gem, skill, aims):
		return false
	Story.save()
	return true


static func _hook(gem: DreamRecord, skill: StringName, aims: StringName) -> bool:
	if refusal(gem, skill) != "":
		return false
	if is_trigger(gem) and aims not in targets_of(gem, skill):
		return false
	gem.linked = skill
	gem.aims = aims if is_trigger(gem) else &""
	return true


## 進夢時給主角：每一招接了什麼。extra_level 是裝備給的輔助等級。
static func sets(extra_level: float = 0.0) -> Dictionary[StringName, SupportSet]:
	var found: Dictionary[StringName, SupportSet] = {}
	for gem: DreamRecord in gems():
		if gem.linked != &"":
			var links: SupportSet = found.get_or_add(gem.linked, SupportSet.new())
			links.add(find(gem.gift), gem.aims)
			links.scale = 1.0 + Damage.SUPPORT_STEP * extra_level
	return found


## 下一張散客單裡是哪一顆：手上和牆上最少的先出，一樣少就隨機。
## 觸發輔助要有第五招才用得到，會了第一招收押來的技能才開始出。
static func next_gift(rng: RandomNumberGenerator) -> StringName:
	var can_trigger := (Story.kept() + Shelf.stored()).any(
		func(record: DreamRecord) -> bool: return taught(record.client_id, record.gift) != &""
	)
	var counts: Dictionary[StringName, float] = {}
	for support: SupportData in ALL:
		if support.trigger == &"" or can_trigger:
			# 觸發輔助多算一顆，才不會一連好幾張單都是它。
			counts[support.id] = rng.randf() * 0.5 + float(support.trigger != &"")
	for gem: DreamRecord in Story.kept() + Shelf.stored():
		if counts.has(gem.gift):
			counts[gem.gift] += 1.0
	for job: Commission in Story.board + [Story.job]:
		if job != null and counts.has(job.gift):
			counts[job.gift] += 1.0
	var best: StringName = ALL[0].id
	for id: StringName in counts:
		if counts[id] < counts[best]:
			best = id
	return best


## 讀完存檔後整理：舊存檔沒寫裡面是什麼的補上，接錯的拆下來。
static func tidy() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Story.records.size()
	var held := Story.kept() + Shelf.stored()
	for record: DreamRecord in held:
		if find(record.gift) == null and skill_of(record.gift) == null:
			record.gift = &""
	for record: DreamRecord in held:
		if not record.is_main and record.gift == &"":
			record.gift = next_gift(rng)
	for job: Commission in Story.board + [Story.job]:
		if job == null or job.is_main or skill_of(job.gift) != null:
			continue
		if find(job.gift) == null:
			job.gift = next_gift(rng)
	_tidy_keys()
	for gem: DreamRecord in gems():
		var skill := gem.linked
		var aims := gem.aims
		gem.linked = &""
		gem.aims = &""
		if skill != &"":
			_hook(gem, skill, aims)
