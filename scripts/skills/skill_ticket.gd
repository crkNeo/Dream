class_name SkillTicket
extends Skill
## 當票飛擲：丟出一把當票，黏在敵人身上，時間到自動引爆。黏越多越痛。

## 角度小，4 格內對準就能全黏在同一隻身上。
const SPREAD := 12.0
const SPEED := 420.0


func begin() -> void:
	super.begin()
	if _is_helped():
		owner.aim = AimHelp.line(owner, data.reach * TdMap.TILE)


func release() -> void:
	for index: int in count():
		var part := float(index) / maxf(count() - 1.0, 1.0) - 0.5
		var ticket := TdTicket.new()
		ticket.skill = self
		ticket.order = index
		ticket.stride = stride
		ticket.heading = owner.aim.rotated(deg_to_rad(part * SPREAD))
		ticket.speed = SPEED
		ticket.start(owner.ground + owner.aim * 6.0, owner.map)
		owner.get_parent().add_child(ticket)
