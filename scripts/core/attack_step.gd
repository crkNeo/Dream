class_name AttackStep
extends Resource
## 普攻其中一段的時間、範圍與手感。時間單位是秒，距離單位是像素。

@export_range(0.0, 0.5, 0.01) var startup := 0.07
@export_range(0.02, 0.5, 0.01) var active := 0.07
@export_range(0.0, 1.0, 0.01) var recovery := 0.2
## 收招進行到這個比例後，可以接下一段或走開。
@export_range(0.0, 1.0, 0.05) var chain_at := 0.4
@export var reach := 52.0
@export var height := 52.0
## 技能倍率，1.0 就是 100%。
@export var power := 1.0
## 出招時往前踏的距離。
@export var lunge := 8.0
@export var knockback := 60.0
@export var staggers := false
@export_range(0.0, 0.2, 0.005) var hitstop := 0.04
@export var shake := 0.0


func hit_end() -> float:
	return startup + active


func chain_time() -> float:
	return hit_end() + recovery * chain_at


func total_time() -> float:
	return hit_end() + recovery
