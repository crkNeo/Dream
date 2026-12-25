class_name SkillWhisper
extends Skill
## 耳語迷魂：一句悄悄話在敵人之間傳開。越後面聽到的人越著迷。

var _target: TdEnemy


func refusal() -> String:
	return "附近沒有敵人" if first_target() == null else ""


## 出手時就認定第一個目標。他先倒下的話，換一個最近的。
func begin() -> void:
	super.begin()
	_target = first_target()


func release() -> void:
	var target := _target
	if not is_instance_valid(target) or not target.is_alive():
		target = first_target()
	_target = null
	if target == null:
		# 自動再放的那次沒找到人，不退冷卻。
		if not is_echo:
			cooldown_left = minf(cooldown_left, TdPlayer.BROKEN_COOLDOWN)
			# 冷卻退了，自動再放的那次也要取消，不然等於白送一次。
			casts_left = 0
		return
	owner.whisper_begun.emit()
	var rumor := TdWhisper.new()
	rumor.start(self, target)
	owner.get_parent().add_child(rumor)


## 離游標最近、看得到、還沒倒戈的敵人。
func first_target() -> TdEnemy:
	return nearest(owner.target_point, owner.ground, data.reach * TdMap.TILE, {})


## 從 from 看得到、在 reach 之內，離 center 最近的敵人。
func nearest(
	center: Vector2, from: Vector2, reach: float, skipped: Dictionary[int, bool]
) -> TdEnemy:
	var best: TdEnemy = null
	var best_rank := INF
	for actor: TdActor in owner.living_enemies():
		var enemy := actor as TdEnemy
		if enemy == null or skipped.has(enemy.get_instance_id()):
			continue
		if enemy.ground.distance_to(from) > reach:
			continue
		# 已經倒戈的排最後，免得浪費。
		var rank := enemy.ground.distance_to(center) + (1000.0 if enemy.is_in_love() else 0.0)
		if rank < best_rank and (owner.map == null or owner.map.has_sight(from, enemy.ground)):
			best = enemy
			best_rank = rank
	return best
