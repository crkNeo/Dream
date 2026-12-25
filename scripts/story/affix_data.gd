class_name AffixData
extends Resource
## 一種詞綴。照 PoE 分前綴和後綴，每階的數值是一個範圍。由 tools/make_gear.py 產生。

## 也是它影響的數值，和天賦共用同一套名稱。
@export var id := &""
@export var text := ""
@export var places: Array[StringName] = []
@export var is_prefix := true
## 特殊功效，一件最多 1 條。
@export var is_special := false
@export var lows: Array[float] = []
@export var tops: Array[float] = []


func can_be(tier: int) -> bool:
	return tops[tier - 1] > 0.0


## roll 是 0 到 1，表示在範圍裡的哪裡。
func value(tier: int, roll: float) -> float:
	var step := 0.01 if _is_ratio() else 1.0
	return snappedf(lerpf(lows[tier - 1], tops[tier - 1], roll), step)


func can_vary(tier: int) -> bool:
	return lows[tier - 1] < tops[tier - 1]


func word(amount: float) -> String:
	return text % _num(amount)


## 給玩家看這一階刷得到多少。
func span(tier: int) -> String:
	if not can_vary(tier):
		return _num(tops[tier - 1])
	return "%s～%s" % [_num(lows[tier - 1]), _num(tops[tier - 1])]


func _is_ratio() -> bool:
	return "%s%%" in text


func _num(amount: float) -> String:
	return str(roundi(amount * (100.0 if _is_ratio() else 1.0)))
