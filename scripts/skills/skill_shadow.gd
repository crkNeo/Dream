class_name SkillShadow
extends Skill
## 黑影蔓延：在指定位置放出一灘黑影。沾到的敵人死掉時，把恐慌傳出去。

## 這次放在哪裡，給特效用。
var spot := Vector2.ZERO


func release() -> void:
	spot = _aimed_spot()
	var pool := TdPool.new()
	pool.skill = self
	pool.place_at(spot, owner.map)
	owner.get_parent().add_child(pool)
