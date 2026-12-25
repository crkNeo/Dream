class_name UpgradeData
extends Resource
## 用錢強化基礎技能：每級多痛、每級多貴。

@export var max_level := 10
## 每升一級，技能倍率多幾成。
@export var power_step := 0.1
## 揮打每級多幾成。它佔了大部分的傷害，一樣多的話大家只會升它。
@export var swing_step := 0.04
## 從 1 級升到 2 級的價錢，之後每級再加 cost_step。
@export var first_cost := 40
@export var cost_step := 20


func power(id: StringName, level: int) -> float:
	return 1.0 + (swing_step if id == Story.LANTERN else power_step) * (level - 1)


func cost(level: int) -> int:
	return first_cost + cost_step * (level - 1)
