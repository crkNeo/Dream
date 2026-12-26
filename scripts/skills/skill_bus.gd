class_name SkillBus
extends Skill
## 公車折返：小公車沿著瞄準的方向開出去，到底或撞牆就折返。

## 多一輛時，兩輛夾多大的角度。
const SPREAD := 14.0


func release() -> void:
	for index: int in count():
		var part := index - (count() - 1) * 0.5
		var bus := TdRideBus.new()
		bus.skill = self
		bus.heading = owner.aim.rotated(deg_to_rad(part * SPREAD))
		bus.reach = data.reach * TdMap.TILE
		bus.wide = reach()
		bus.start(owner.ground, owner.map)
		owner.get_parent().add_child(bus)
