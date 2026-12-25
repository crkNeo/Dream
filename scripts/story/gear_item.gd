class_name GearItem
extends RefCounted
## 撿到的一件東西：什麼底材、最高幾階、有哪些詞綴。

enum Rarity { PLAIN, MAGIC, RARE, LEGEND }

const NAMES: Array[String] = ["普通", "特別", "稀有", "傳奇"]
const TINTS: Array[Color] = [
	Color(0.82, 0.82, 0.86), Color(0.55, 0.68, 1.0), Color(1.0, 0.87, 0.38), Color(1.0, 0.6, 0.24)
]


## 一條詞綴：哪一種、第幾階、在範圍裡的哪裡。
class Affix:
	var data: AffixData
	var tier := 1
	var roll := 0.0

	func value() -> float:
		return data.value(tier, roll)

	func word() -> String:
		return data.word(value())


var base: GearBase
## 詞綴最高幾階，掉下來的時候就定了，之後重洗也不會超過。
var level := 1
var affixes: Array[Affix] = []


static func create(from: GearBase, tier_cap: int = 1) -> GearItem:
	var item := GearItem.new()
	item.base = from
	item.level = tier_cap
	return item


## 照詞綴數量算：0 普通、1 到 2 特別、3 到 4 稀有。
func rarity() -> Rarity:
	if base.is_legend:
		return Rarity.LEGEND
	return ceili(affixes.size() / 2.0) as Rarity


func tint() -> Color:
	return TINTS[rarity()]


func has(id: StringName) -> bool:
	return affixes.any(func(affix: Affix) -> bool: return affix.data.id == id)


func pack() -> Dictionary:
	return {
		"base": base.id,
		"level": level,
		"affixes": affixes.map(func(affix: Affix) -> Array:
			return [affix.data.id, affix.tier, affix.roll]),
	}


## 讀存檔。底材不認得就回傳空的，詞綴不認得就只丟掉那一條。
static func unpack(data: Variant) -> GearItem:
	if not data is Dictionary or not data.get("base") is String:
		return null
	var from := Gear.find_base(StringName(data["base"]))
	if from == null or not data.get("level") is float or not data.get("affixes") is Array:
		return null
	var item := GearItem.create(from, clampi(int(data["level"]), 1, Gear.RULES.last_tier))
	for entry: Variant in data["affixes"]:
		if not entry is Array or entry.size() != 3 or not entry[0] is String:
			continue
		var kind := Gear.find_affix(StringName(entry[0]))
		if kind == null or not (entry[1] is float and entry[2] is float) or item.has(kind.id):
			continue
		var affix := Affix.new()
		affix.data = kind
		affix.tier = clampi(int(entry[1]), 1, Gear.RULES.last_tier)
		affix.roll = clampf(entry[2], 0.0, 1.0)
		if kind.can_be(affix.tier):
			item.affixes.append(affix)
	return item
