extends Node
## 自動演一遍第一晚，由 record_story.bat 錄成 tests/output/story.avi。

var _shop: Shop
var _room: TdRoom
var _is_fighting := false
var _turn := 0


func _ready() -> void:
	seed(7)
	Story.is_testing = true
	Story.is_filming = true
	_play.call_deferred()


func _play() -> void:
	Story.reset()
	await _open_shop()
	await _until(func() -> bool: return _shop.talk.visible)
	await _read()
	await _until(func() -> bool: return _shop.ticket.visible)
	await _wait(2.4)
	_shop.ticket.close(0)
	await _until(func() -> bool: return _shop.talk.visible)
	await _read()
	await _wait(1.6)
	_shop.interact(&"lamp")
	await _until(func() -> bool: return _shop.guest != null)
	await _until(func() -> bool: return not _shop.is_busy)
	await _wait(1.2)
	_shop.interact(&"guest")
	await _wait(0.3)
	while not _shop.ticket.visible:
		await _read()
		await get_tree().process_frame
	await _wait(3.4)
	_shop.ticket.close(0)
	await _until(func() -> bool: return _shop.light() == "open")
	await _shop.hero.walk([
		Vector2(124, 156), Vector2(122, 100), Shop.DOORWAY, Vector2(94, 90)
	])
	await _wait(0.8)
	_shop.interact(&"dream")
	await _wait(2.2)
	await _show_dream()
	await _show_king()
	await _open_shop()
	await _until(func() -> bool: return _shop.talk.visible)
	await _wait(0.2)
	await _read()
	await _until(func() -> bool: return _shop.dawn.visible)
	await _wait(5.0)
	get_tree().quit()


func _show_dream() -> void:
	_close()
	_room = (load(Story.DREAM) as PackedScene).instantiate() as TdRoom
	add_child(_room)
	var player := _room.player
	player.scripted = true
	while _room.is_building:
		await get_tree().process_frame
	await _wait(3.4)
	# 把一群混合的怪放到面前，看得到新的兩種。
	for enemy: TdEnemy in _room.enemies():
		if not enemy.is_guard:
			enemy.get_parent().remove_child(enemy)
			enemy.queue_free()
	var kinds := [
		TdEnemy.Kind.SHADE, TdEnemy.Kind.SHADE, TdEnemy.Kind.SHADE, TdEnemy.Kind.THROWER,
		TdEnemy.Kind.THROWER, TdEnemy.Kind.KEEPER,
	]
	var spots: Array[Vector2] = []
	for index: int in 60:
		var at := player.ground + Vector2.from_angle(index * 2.4) * (92.0 + index % 5 * 14.0)
		if _room.map.fits(at, 14.0) and _room.map.has_sight(player.ground, at):
			spots.append(at)
	for index: int in mini(kinds.size(), spots.size()):
		_room.spawn_enemy(spots[index * (spots.size() / kinds.size())], kinds[index])
	_is_fighting = true
	await _wait(14.0)
	_is_fighting = false
	player.move_direction = Vector2.ZERO


## 打王，王停下來，先按左鍵按到一半反悔，再放下燈。
func _show_king() -> void:
	await _room.story.pass_door()
	_room.camera.zoom = Vector2.ONE
	await _wait(2.0)
	_is_fighting = true
	await _wait(12.0)
	_room.boss.health = 2.0
	await _until(func() -> bool: return _room.boss.has_stopped)
	_is_fighting = false
	_room.player.move_direction = Vector2.ZERO
	var verdict := _room.story.verdict
	await _until(func() -> bool: return verdict.stage == TdVerdict.Stage.CHOICE)
	await _wait(2.4)
	verdict.held[TdVerdict.Side.STRIKE] = true
	await _wait(0.7)
	verdict.held[TdVerdict.Side.STRIKE] = false
	await _wait(1.6)
	verdict.held[TdVerdict.Side.SPARE] = true
	await _until(func() -> bool: return verdict.picked >= 0)
	verdict.held[TdVerdict.Side.SPARE] = false
	await _until(func() -> bool: return not verdict.is_busy())
	await _wait(1.6)
	Story.finish_dream(6)


## 簡單的打法：對準最近的，靠近就揮打，技能輪流放。
func _physics_process(_delta: float) -> void:
	if not _is_fighting or _room == null:
		return
	var player := _room.player
	player.heal(0.2)
	player.aim_with_pad(Vector2.ZERO)
	var best: TdActor = null
	for enemy: TdActor in player.living_enemies():
		if (enemy as TdEnemy).is_guard and enemy != _room.boss:
			continue
		if best == null or _gap(enemy) < _gap(best):
			best = enemy
	if best == null:
		player.move_direction = Vector2.ZERO
		return
	var away := best.ground - player.ground
	player.look = away.normalized()
	player.target_point = best.ground
	player.move_direction = away.normalized() if away.length() > 40.0 else Vector2.ZERO
	if away.length() < 48.0:
		player.press_attack()
	_turn += 1
	if _turn % 75 == 0:
		player.press_skill((_turn / 75) % player.skills.size())


func _gap(enemy: TdActor) -> float:
	return enemy.ground.distance_to(_room.player.ground)


func _open_shop() -> void:
	_close()
	_shop = (load(Story.SHOP) as PackedScene).instantiate() as Shop
	add_child(_shop)
	await get_tree().process_frame


func _close() -> void:
	for scene: Node in [_shop, _room]:
		if is_instance_valid(scene):
			remove_child(scene)
			scene.queue_free()
	_shop = null
	_room = null


## 每句等字出完，再停一下。
func _read() -> void:
	while _shop.talk.visible:
		await _wait(0.9 + _shop.talk.current().text.length() * 0.085)
		_shop.talk._shown = 999.0
		_shop.talk.advance()


func _until(is_done: Callable) -> void:
	while not is_done.call():
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
