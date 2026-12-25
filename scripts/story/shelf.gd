class_name Shelf
extends RefCounted
## 收押的夢怎麼處置：架上才生效，庫房只是放著；隨時可以歸還，或打散成碎屑。

## 庫房幾格。
const ROOM := 24
## 熟客的夢押滿幾晚就烙印。烙印後歸還，東西先掛在牆上，不會當場給。
const BRAND := 3


static func stored() -> Array[DreamRecord]:
	return Story.records.filter(
		func(record: DreamRecord) -> bool:
			return record.fate == DreamRecord.Fate.KEPT and record.stored
	)


## 架上和庫房都沒位置了。
static func is_full() -> bool:
	return Story.kept().size() >= Story.SHELF_SIZE and stored().size() >= ROOM


## 收進庫房。接著的輔助會拆下來。回傳不行的理由。
static func store(record: DreamRecord) -> String:
	if stored().size() >= ROOM:
		return "庫房滿了，先歸還或打散幾個"
	record.stored = true
	_after(record)
	return ""


static func lift(record: DreamRecord) -> String:
	if Story.kept().size() >= Story.SHELF_SIZE:
		return "架子滿了，先收幾個進庫房"
	record.stored = false
	_after(record)
	return ""


## 還要幾晚烙印。只有熟客的夢會，其他的是 -1。
static func nights_left(record: DreamRecord) -> int:
	if record.client_id not in Commission.REGULARS:
		return -1
	return maxi(BRAND - record.nights_held(Story.night), 0)


## 這位熟客的夢還押著，而且已經烙印。
static func is_branded(who: StringName) -> bool:
	return (Story.kept() + stored()).any(
		func(record: DreamRecord) -> bool:
			return record.client_id == who and nights_left(record) == 0
	)


## 架上烙印過的招。
static func branded() -> Array[StringName]:
	var found: Array[StringName] = []
	for record: DreamRecord in Story.kept():
		if nights_left(record) == 0:
			found.append(Commission.skill_of(record.client_id))
	return found


## 歸還會拿到什麼，寫給玩家看的。
static func gift_of(record: DreamRecord) -> String:
	var legend := Commission.legend_of(record.client_id)
	if legend == &"":
		return "%d 個自選碎屑" % record.worth
	if Gear.owns(Gear.find_base(legend)):
		return "已經拿走了"
	if nights_left(record) == 0:
		return Commission.thing_of(record.client_id) + "（先掛在牆上）"
	return Gear.find_base(legend).title


## 散客的可以選要哪一種碎屑，沒選就隨機。
static func give_back(record: DreamRecord, kind: StringName = &"") -> void:
	var legend := Commission.legend_of(record.client_id)
	if legend == &"":
		record.picked = kind
		_give_shards(record, record.worth, kind)
	elif nights_left(record) != 0:
		if not Gear.owns(Gear.find_base(legend)):
			Gear.give_legend(legend)
	else:
		record.is_left = true
	record.fate = DreamRecord.Fate.RETURNED
	_after(record)


## 打散拿到幾個碎屑。比歸還多，但那個夢永遠不見。
static func dust_of(record: DreamRecord) -> int:
	return roundi(record.worth * Commission.RULES.scatter_more)


static func scatter(record: DreamRecord) -> void:
	_give_shards(record, dust_of(record))
	record.fate = DreamRecord.Fate.SCATTERED
	record.is_left = record.is_main
	_after(record)


static func _give_shards(record: DreamRecord, count: int, kind: StringName = &"") -> void:
	var from := hash([record.client, record.night, Story.records.find(record)])
	var own := Commission.shard_of(record.client_id)
	for index: int in count:
		Gear.give_shard(kind if kind != &"" else Gear.shard_kind(from, index, own))


## 夢離開架子，接著的輔助和靠它才有的招式都要跟著拆。
static func _after(record: DreamRecord) -> void:
	record.linked = &""
	record.aims = &""
	Links.tidy()
	Story.save()


## 留在鋪子裡擺著的東西，照拿到的順序。畫的是那件傳奇的圖示。
## 可以拿的時候，收押著的那幾件也擺出來；拿走的就不在牆上了。
static func things() -> Array[GearBase]:
	var found: Array[GearBase] = []
	for record: DreamRecord in Story.records:
		var base := Gear.find_base(Commission.legend_of(record.client_id))
		if base != null and not Gear.owns(base) and (record.is_left or can_take()):
			found.append(base)
	return found


## 主線的傳奇一定拿得到：清除、收押、打散的，東西都留在鋪子，到了那一晚就能拿下來。
static func can_take() -> bool:
	# 後面幾晚還沒寫好的版本，寫好的都玩完就能拿，不然永遠等不到那一晚。
	return Story.night >= mini(Commission.RULES.legend_night, Commission.PLANS.size() + 1)


## 全部拿下來，回傳拿到哪幾件。
static func take_things() -> Array[GearBase]:
	var found := things()
	for base: GearBase in found:
		Gear.give_legend(base.id)
	Story.save()
	return found
