class_name SkillStamp
extends Skill
## 蓋章重壓：巨大的印章從天上砸在指定的位置，打斷敵人。


func _wanted_spot() -> Vector2:
	return AimHelp.spot(owner, data.reach * TdMap.TILE) if _is_helped() else super._wanted_spot()


func release() -> void:
	var stamp := TdStamp.new()
	stamp.skill = self
	stamp.stride = stride
	stamp.place_at(_aimed_spot(), owner.map)
	owner.get_parent().add_child(stamp)


## 落地的那一刻。
func land(at: Vector2, boost: float = stride) -> void:
	owner.stamp_landed.emit(at, reach())
	for foe: TdActor in _foes_around(at):
		var push := (foe.ground - at).normalized()
		var hit := make_hit([], boost)
		hit.staggers = true
		owner.deal(foe, hit, push if push != Vector2.ZERO else owner.aim, hitstop(0.08), 6.0)
