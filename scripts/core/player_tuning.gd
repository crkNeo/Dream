class_name PlayerTuning
extends Resource
## 主角的手感數值。在編輯器打開 data/player_tuning.tres 就能調。

## 1 格等於幾個像素。
@export var tile := 32.0

@export_group("移動")
## 每秒幾格。
@export var move_speed := 5.0
@export_range(0.0, 0.3, 0.01) var accel_time := 0.05
@export_range(0.0, 0.3, 0.01) var stop_time := 0.04

@export_group("閃避")
## 閃避幾格。
@export var dodge_distance := 3.0
@export_range(0.05, 1.0, 0.01) var dodge_time := 0.25
@export_range(0.0, 1.0, 0.01) var dodge_invulnerable := 0.25
@export_range(0.0, 5.0, 0.05) var dodge_cooldown := 1.2

@export_group("攻擊")
@export var weapon_damage := 20.0
@export_range(0.0, 1.0, 0.01) var crit_base := 0.07
@export var crit_damage := 1.5
## 提早按多久還算數。
@export_range(0.0, 0.5, 0.01) var input_buffer := 0.2
## 兩個技能之間至少隔多久。揮打和閃避不受影響。
@export_range(0.0, 1.5, 0.05) var skill_gap := 0.45
## 技能提早按多久還算數。間隔中按的一律會記住。
@export_range(0.0, 1.0, 0.05) var skill_buffer := 0.4
## 收招後多久內再按，會接下一段。
@export_range(0.0, 1.0, 0.05) var combo_window := 0.35
## 按住按鍵就連續揮打。
@export var hold_to_attack := true
@export var combo: Array[AttackStep] = []

@export_group("睡意")
@export var max_sleep := 100.0
@export_range(0.0, 1.0, 0.01) var hurt_time := 0.2
@export_range(0.0, 2.0, 0.05) var hurt_invulnerable := 0.6


func speed_px() -> float:
	return move_speed * tile


func dodge_px() -> float:
	return dodge_distance * tile
