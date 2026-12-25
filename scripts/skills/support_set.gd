class_name SupportSet
extends RefCounted
## 一招接了哪些輔助，加起來怎麼改變這招。

var all: Array[SupportData] = []
## 裝備「輔助等級」給的加成，效果乘多少。
var scale := 1.0
## 觸發輔助指定的那一招，和進夢後做出來的觸發器。
var aims := &""
var trigger: Trigger


func add(support: SupportData, target: StringName = &"") -> void:
	all.append(support)
	if support.trigger != &"":
		aims = target


func power() -> float:
	var total := 1.0
	for support: SupportData in all:
		# 等級越高，連發少掉的威力越少，不會變成不用付代價。
		total *= 1.0 - (1.0 - support.power) / scale
	return total


func extra_casts() -> int:
	var total := 0
	for support: SupportData in all:
		total += support.extra_casts
	return total


## 每次命中多疊的那層恐慌，用幾成傷害算。
func fear() -> float:
	var total := 0.0
	for support: SupportData in all:
		total += support.fear
	return total * scale


## 把輔助的效果加進這一下。
func put_on(hit: HitInfo, weapon: float) -> void:
	hit.fear = fear()
	hit.trigger = trigger
	for support: SupportData in all:
		hit.charm += support.charm * scale * hit.amount / weapon
		if support.burst > 0.0:
			hit.burst = support
