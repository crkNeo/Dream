class_name SkillBulb
extends Skill
## 燈泡散射：扇形丟出一把小燈泡，貼臉可以全中。

const SPREAD := 52.0


func begin() -> void:
	super.begin()
	if _is_helped():
		owner.aim = AimHelp.line(owner, data.reach * TdMap.TILE)


func release() -> void:
	for index: int in count():
		var part := float(index) / maxf(count() - 1.0, 1.0) - 0.5
		var bulb := TdBulb.new()
		bulb.skill = self
		bulb.heading = owner.aim.rotated(deg_to_rad(part * SPREAD))
		bulb.speed = randf_range(430.0, 500.0)
		bulb.reach = data.reach * TdMap.TILE * randf_range(0.92, 1.06)
		bulb.start(owner.ground + owner.aim * 6.0, owner.map)
		owner.get_parent().add_child(bulb)
