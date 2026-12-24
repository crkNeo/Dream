class_name SkillShadow
extends Skill
## 黑影蔓延：在指定位置放出一灘黑影。沾到的敵人死掉時，把恐慌傳出去。

## 這次放在哪裡，給特效用。
var spot := Vector2.ZERO


func release() -> void:
	spot = _spot()
	var pool := TdPool.new()
	pool.skill = self
	pool.place_at(spot, owner.map)
	owner.get_parent().add_child(pool)


## 不超過施法距離，也不能隔著房子放。
func _spot() -> Vector2:
	var offset := (owner.target_point - owner.ground).limit_length(data.reach * TdMap.TILE)
	if owner.map == null:
		return owner.ground + offset
	for part: int in range(10, 0, -1):
		var found := owner.ground + offset * part * 0.1
		if owner.map.has_sight(owner.ground, found):
			return found
	return owner.ground
