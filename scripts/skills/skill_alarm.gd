class_name SkillAlarm
extends Skill
## 鬧鐘三連震：鬧鐘砸在身前，連震三次，一圈比一圈大。站在鬧鐘旁邊的三次都會被震到。

## 鬧鐘砸在身前多遠。
const AHEAD := 26.0


func release() -> void:
	var clock := TdAlarm.new()
	clock.skill = self
	clock.stride = stride
	var spot := owner.ground + owner.aim * AHEAD
	var is_open := owner.map == null or owner.map.has_sight(owner.ground, spot)
	clock.place_at(spot if is_open else owner.ground, owner.map)
	owner.get_parent().add_child(clock)


## 第幾圈有多大，最後一圈才是整個範圍。
func ring_of(beat: int) -> float:
	return reach() * lerpf(0.5, 1.0, float(beat) / maxf(data.count - 1.0, 1.0))


## 震一次。beat 從 0 開始。
func shake(at: Vector2, beat: int, boost: float) -> void:
	var wide := ring_of(beat)
	owner.alarm_shook.emit(at, wide, beat)
	for foe: TdActor in _foes_around(at):
		if foe.ground.distance_to(at) > wide + foe.radius * 0.5:
			continue
		var push := (foe.ground - at).normalized()
		var hit := make_hit([], boost)
		owner.deal(foe, hit, push if push != Vector2.ZERO else owner.aim, hitstop(0.05), 2.5)
