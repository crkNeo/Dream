class_name SkillDraw
extends Skill
## 號碼開獎：身邊的敵人頭上滾出號碼，過一下一起開獎。開獎前打他越多，開出來越大。


func refusal() -> String:
	return "附近沒有敵人" if _foes_around(owner.ground).is_empty() else ""


func release() -> void:
	owner.bell_rung.emit(owner.ground, reach(), true)
	var index := 0
	for foe: TdActor in _foes_around(owner.ground):
		var ball := TdDraw.new()
		ball.skill = self
		ball.stride = stride
		ball.target = foe
		ball.seen_health = foe.health
		# 一顆接一顆開，才看得出每個人開多少。
		ball.wait = data.delay + index * 0.06
		index += 1
		owner.get_parent().add_child(ball)


## 開獎。lost 是滾號碼這段時間他掉了多少體力。
func open(foe: TdActor, lost: float, boost: float) -> void:
	var hit := make_hit([], boost)
	hit.amount += minf(lost * data.after_power, hit.amount * data.after_step)
	owner.deal(foe, hit, (foe.ground - owner.ground).normalized(), hitstop(0.05), 3.0)
