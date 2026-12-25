class_name SkillBell
extends Skill
## 按櫃台鈴：震開身邊的敵人。鈴留在原地，過一會兒自己再響一次。


func release() -> void:
	var bell := TdBell.new()
	bell.skill = self
	bell.stride = stride
	bell.place_at(owner.ground, owner.map)
	owner.get_parent().add_child(bell)
	ring(owner.ground, false)


## 響一次，把圓圈裡的敵人往外推。
func ring(at: Vector2, is_echo: bool, boost: float = stride) -> void:
	owner.bell_rung.emit(at, reach(), is_echo)
	for foe: TdActor in _foes_around(at):
		var push := (foe.ground - at).normalized()
		var hit := make_hit_of(data.after_power if is_echo else data.power, [], boost)
		owner.deal(foe, hit, push if push != Vector2.ZERO else owner.aim, hitstop(0.05), 2.0)
