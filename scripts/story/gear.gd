class_name Gear
extends RefCounted
## 裝備的規則：怎麼掉、怎麼裝、碎屑怎麼改。東西放在 Story.bag 和 Story.worn。

const RULES := preload("res://data/gear.tres")
const HERO := preload("res://art/figures/hero.tres")
## 紅鞋和綠外套一起穿。
const BOTH := preload("res://art/figures/hero_both.tres")
const SIDE_MOST := 2
## 身上三件，再加口袋三格。
const PLACES: Array[StringName] = [&"lantern", &"coat", &"shoes", &"pocket", &"pocket", &"pocket"]
const PLACE_NAMES: Array[String] = ["提燈", "外套", "鞋", "口袋", "口袋", "口袋"]
## 碎屑。預知的「先看結果」還沒做。
const SHARDS: Array[StringName] = [&"fear", &"desire", &"repeat", &"wake"]
const SHARD_NAMES: Dictionary[StringName, String] = {
	&"fear": "恐懼", &"desire": "慾望", &"repeat": "重複", &"wake": "清醒"
}
const SHARD_TINTS: Dictionary[StringName, Color] = {
	&"fear": Color(0.7, 0.52, 1.0), &"desire": Color(1.0, 0.56, 0.74),
	&"repeat": Color(1.0, 0.76, 0.36), &"wake": Color(0.5, 0.74, 1.0)
}


static func find_base(id: StringName) -> GearBase:
	for base: GearBase in RULES.bases:
		if base.id == id:
			return base
	return null


## 主線的傳奇：撿到的那一種，或客人送的那一種。
static func find_legend(pair: StringName, is_gift: bool) -> GearBase:
	for base: GearBase in RULES.bases:
		if pair != &"" and base.pair == pair and base.is_gift == is_gift:
			return base
	return null


static func find_affix(id: StringName) -> AffixData:
	for affix: AffixData in RULES.affixes:
		if affix.id == id:
			return affix
	return null


# ---- 掉落 ----


static func roll(rng: RandomNumberGenerator, tier_cap: int, count: int) -> GearItem:
	var bases := RULES.bases.filter(func(base: GearBase) -> bool: return not base.is_legend)
	# 先選部位再選底材，不然口袋的東西會佔一半。
	var place: StringName = PLACES[rng.randi() % PLACES.size()]
	bases = bases.filter(func(base: GearBase) -> bool: return base.place == place)
	var item := GearItem.create(bases[rng.randi() % bases.size()], tier_cap)
	for index: int in count:
		_add_affix(item, rng)
	return item


## 打倒一隻會掉什麼。tier 是單子的階級，more 是掉寶增加幾成。
static func drops(
	rng: RandomNumberGenerator, tier: int, is_guard: bool, is_boss: bool, more: float = 0.0
) -> Array[GearItem]:
	var cap := RULES.tier_cap(tier)
	if is_boss or is_guard:
		var found: Array[GearItem] = []
		if is_boss:
			found = [roll(rng, cap, rng.randi_range(3, 4)), roll(rng, cap, rng.randi_range(1, 2))]
		else:
			var is_rare := rng.randf() < RULES.guard_rare
			found = [roll(rng, cap, rng.randi_range(3, 4) if is_rare else rng.randi_range(1, 2))]
		# 一定會掉的沒有機率可以加，改成多掉一件的機會。
		for index: int in found.size():
			if rng.randf() < more:
				found.append(roll(rng, cap, rng.randi_range(1, 2)))
		return found
	if rng.randf() >= RULES.enemy_chance * (1.0 + more):
		return []
	return [roll(rng, cap, 0 if rng.randf() < RULES.plain_share else rng.randi_range(1, 2))]


## 夢裡撿到的帶回鋪子。同一張單撿過的不會再給一次。
static func collect(loot: Dictionary[String, GearItem]) -> void:
	for id: String in loot:
		if id in Story.job.looted:
			continue
		Story.job.looted.append(id)
		var base := loot[id].base
		if base.is_legend:
			give_legend(base.pair, base.is_gift)
		else:
			Story.bag.append(loot[id])


## 這張單的第幾個碎屑是哪一種，重打時不會變。own 是這個夢自己的屬性，佔一半。
static func shard_kind(map_seed: int, index: int, own: StringName) -> StringName:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_seed, index])
	if rng.randf() < RULES.own_shard:
		return own
	var others := SHARDS.filter(func(kind: StringName) -> bool: return kind != own)
	return others[rng.randi() % others.size()]


static func give_shard(kind: StringName) -> void:
	Story.bits[kind] = Story.bits.get(kind, 0) + 1


# ---- 穿脫 ----


## 裝上木箱裡的第幾件，回傳不行的理由。身上的直接換，口袋要有空格。
static func wear(index: int) -> String:
	var item := Story.bag[index]
	var slot := -1
	for spot: int in PLACES.size():
		if PLACES[spot] == item.base.place and (slot < 0 or Story.worn[spot] == null):
			slot = spot
			if Story.worn[spot] == null:
				break
	if item.base.place == &"pocket" and Story.worn[slot] != null:
		return "口袋滿了，先拿下一個"
	Story.bag.remove_at(index)
	if Story.worn[slot] != null:
		Story.bag.insert(index, Story.worn[slot])
	Story.worn[slot] = item
	Story.save()
	return ""


static func take_off(slot: int) -> String:
	if Story.bag.size() >= RULES.bag_size:
		return "木箱滿了"
	Story.bag.append(Story.worn[slot])
	Story.worn[slot] = null
	Story.save()
	return ""


## 拿到傳奇：已經有另一種就原地換掉；那一格空著就直接穿上，不然放進木箱。滿了也放，不能弄丟。
static func give_legend(pair: StringName, is_gift: bool) -> void:
	var item := GearItem.create(find_legend(pair, is_gift))
	for own: GearItem in Story.worn + Story.bag:
		if own != null and own.base.pair == pair:
			own.base = item.base
			return
	# 有代價的先放木箱，要不要戴讓玩家自己決定。
	var has_cost := item.base.stats.has(&"dull") or item.base.stats.has(&"near")
	var slot := PLACES.find(item.base.place)
	while not has_cost and slot >= 0:
		if Story.worn[slot] == null:
			Story.worn[slot] = item
			return
		slot = PLACES.find(item.base.place, slot + 1)
	Story.bag.append(item)


## 拆掉，換成 1 到 3 個隨機碎屑。
static func scrap(index: int) -> String:
	var item := Story.bag[index]
	if item.base.is_legend:
		return "傳奇不能拆"
	for time: int in 1 + floori(item.affixes.size() / 2.0):
		give_shard(SHARDS.pick_random())
	Story.bag.remove_at(index)
	Story.save()
	return ""


# ---- 碎屑 ----


## 不能用的理由，空的就是可以。
static func refusal(kind: StringName, item: GearItem) -> String:
	if item.base.is_legend:
		return "傳奇不能改"
	if Story.bits.get(kind, 0) <= 0:
		return "沒有%s碎屑" % SHARD_NAMES[kind]
	if kind == &"desire":
		return "詞綴滿 4 條了" if item.affixes.size() >= SIDE_MOST * 2 else ""
	if item.affixes.is_empty():
		return "沒有詞綴"
	if kind == &"repeat" and _loose(item).is_empty():
		return "沒有可以重刷的數字"
	return ""


## 恐懼重洗全部、慾望加一條、重複重刷一條的數字、清醒拿掉一條。
static func craft(kind: StringName, item: GearItem) -> String:
	var reason := refusal(kind, item)
	if reason != "":
		return reason
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	match kind:
		&"fear":
			var count := item.affixes.size()
			item.affixes.clear()
			for index: int in count:
				_add_affix(item, rng)
		&"desire":
			_add_affix(item, rng)
		&"repeat":
			var loose := _loose(item)
			loose[rng.randi() % loose.size()].roll = rng.randf()
		&"wake":
			item.affixes.remove_at(rng.randi() % item.affixes.size())
	Story.bits[kind] -= 1
	Story.save()
	return ""


static func _loose(item: GearItem) -> Array[GearItem.Affix]:
	return item.affixes.filter(func(affix: GearItem.Affix) -> bool:
		return affix.data.can_vary(affix.tier))


## 加一條：同一種不重複、前後綴各最多 2 條、特殊功效最多 1 條。
static func _add_affix(item: GearItem, rng: RandomNumberGenerator) -> void:
	var tier := rng.randi_range(1, item.level)
	var sides := {true: 0, false: 0}
	var has_special := false
	for affix: GearItem.Affix in item.affixes:
		sides[affix.data.is_prefix] += 1
		has_special = has_special or affix.data.is_special
	var pool := RULES.affixes.filter(func(data: AffixData) -> bool:
		return (
			item.base.place in data.places and data.can_be(tier) and not item.has(data.id)
			and sides[data.is_prefix] < SIDE_MOST and not (has_special and data.is_special)
		))
	var added := GearItem.Affix.new()
	added.data = pool[rng.randi() % pool.size()]
	added.tier = tier
	added.roll = rng.randf()
	item.affixes.append(added)


# ---- 帶進夢裡 ----


static func is_bare() -> bool:
	return Story.worn.all(func(item: GearItem) -> bool: return item == null)


## 穿著的全部加起來，和天賦用同一套名稱。
static func totals() -> Dictionary[StringName, float]:
	var sums: Dictionary[StringName, float] = {}
	for item: GearItem in Story.worn:
		if item == null:
			continue
		for stat: StringName in item.base.stats:
			sums[stat] = sums.get(stat, 0.0) + item.base.stats[stat]
		for affix: GearItem.Affix in item.affixes:
			sums[affix.data.id] = sums.get(affix.data.id, 0.0) + affix.value()
	return sums


## 每一招的倍率：改造台的級數，加上裝備給的等級。
static func powers(talents: Talents) -> Dictionary[StringName, float]:
	var found: Dictionary[StringName, float] = {}
	for id: StringName in [Story.LANTERN] + Links.SKILLS.map(func(data: SkillData) -> StringName:
		return data.id):
		var data := Links.skill_of(id)
		var style := SkillData.Style.MELEE if data == null else data.style
		var extra := talents.total(&"level_all")
		extra += talents.total(StringName("level_" + Talents.STYLES[style]))
		found[id] = Story.UPGRADES.power(id, Story.level_of(id) + int(extra))
	return found


## 主角現在的樣子。只有傳奇會換裝。
# ponytail: 會換裝的只有外套和鞋兩件，一起穿的樣子是一張固定的圖。第三件出現時，改成照組合找圖。
static func look() -> FigureSheet:
	var found: Array[FigureSheet] = []
	for item: GearItem in Story.worn:
		if item != null and item.base.sheet != null:
			found.append(item.base.sheet)
	if found.size() > 1:
		return BOTH
	return HERO if found.is_empty() else found[0]
