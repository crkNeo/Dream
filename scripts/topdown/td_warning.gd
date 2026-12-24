class_name TdWarning
extends Node2D
## 敵人的攻擊範圍預告。貼在地上，永遠畫在角色下面。

const BACK := Color(1.0, 0.22, 0.18, 0.24)
## 倒戈的敵人不會打到主角，換成淡淡的粉紫色。
const SAFE := Color(1.0, 0.5, 0.92, 0.13)
const FILL := Color(1.0, 0.3, 0.2, 0.42)


func _ready() -> void:
	z_index = -1


func _draw() -> void:
	var host := get_parent() as TdEnemy
	if host == null or not host.is_warning():
		return
	var progress := host.warning_progress()
	var back := SAFE if host.is_charmed() else BACK
	var fill := SAFE if host.is_charmed() else FILL
	if host.charge_speed > 0.0:
		var half := host.radius + 3.0
		host.draw_lane(self, host.lane_length, half, back)
		host.draw_lane(self, host.lane_length * progress, half, fill)
	else:
		host.draw_sector(self, host.strike_reach, host.strike_half_angle, back)
		host.draw_sector(self, host.strike_reach * progress, host.strike_half_angle, fill)
