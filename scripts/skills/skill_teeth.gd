class_name SkillTeeth
extends Skill
## 碎牙散射：扇形撒出一把牙，貼臉可以全中。

const SPREAD := 52.0


func release() -> void:
	for index: int in data.count:
		var part := float(index) / maxf(data.count - 1.0, 1.0) - 0.5
		var tooth := TdTooth.new()
		tooth.skill = self
		tooth.heading = owner.aim.rotated(deg_to_rad(part * SPREAD))
		tooth.speed = randf_range(430.0, 500.0)
		tooth.reach = data.reach * TdMap.TILE * randf_range(0.92, 1.06)
		tooth.start(owner.ground + owner.aim * 6.0, owner.map)
		owner.get_parent().add_child(tooth)
