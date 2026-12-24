extends RefCounted
## 會自己打王的機器人：看到預告就走開，來不及就閃避，其他時間一直打。
## 用來量打倒要多久，也用來錄影。

var player: TdPlayer
var room: TdRoom
## 反應時間。越大越像新手。
var delay := 0.22
## 只閃不打，測每一招躲不躲得掉。
var is_pacifist := false


func _init(from_room: TdRoom) -> void:
	room = from_room
	player = room.player


func think() -> void:
	var boss := room.boss
	player.attack_held = false
	player.move_direction = Vector2.ZERO
	if not is_instance_valid(boss) or not boss.is_alive():
		return
	var offset := boss.ground - player.ground
	player.look = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
	player.target_point = boss.ground
	var danger := _danger()
	if danger != null:
		player.move_direction = _way_out(danger)
		if danger.windup - danger.age < 0.16:
			player.press_dodge()
		return
	if boss.move == TdBoss.Move.CHASE and boss._run_left > 0.0 and offset.length() < 90.0:
		player.move_direction = boss.aim.orthogonal()
		player.press_dodge()
		return
	var gap := offset.length()
	if is_pacifist:
		if gap > 100.0:
			player.move_direction = player.look
		return
	if gap > 52.0:
		player.move_direction = player.look
	player.attack_held = gap < 66.0
	for index: int in player.skills.size():
		if gap < 90.0 and player.skills[index].cooldown_left <= 0.0:
			player.press_skill(index)
			break


func _danger() -> TdHazard:
	var worst: TdHazard = null
	for child: Node in room.world.get_children():
		var hazard := child as TdHazard
		if hazard == null or hazard.is_queued_for_deletion() or hazard.age < delay:
			continue
		if not hazard.covers(player.ground, player.radius + 8.0):
			continue
		if worst == null or hazard.windup - hazard.age < worst.windup - worst.age:
			worst = hazard
	return worst


func _way_out(hazard: TdHazard) -> Vector2:
	var offset := player.ground - hazard.ground
	var way := offset.normalized() if offset.length() > 2.0 else player.look.orthogonal()
	if hazard.shape == TdHazard.Shape.LANE:
		way = hazard.aim.orthogonal() * (1.0 if offset.dot(hazard.aim.orthogonal()) >= 0.0 else -1.0)
	# 往外走會掉出場地時，換個方向。
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.4, -2.4]:
		if room.map.fits(player.ground + way.rotated(turn) * 46.0, 9.0):
			return way.rotated(turn)
	return way
