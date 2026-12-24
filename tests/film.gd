extends Node
## 自動玩一段並錄影，用來檢查動起來的樣子。由 record_film.bat 執行。

const LENGTH := 26.0
const REPATH := 0.2

var _room: TdRoom
var _player: TdPlayer
var _grid := AStarGrid2D.new()
var _clock := 0.0
var _repath_left := 0.0
var _heading := Vector2.ZERO


func _ready() -> void:
	_room = (load("res://scenes/topdown_test.tscn") as PackedScene).instantiate() as TdRoom
	_room.first_seed = 11
	add_child(_room)
	_player = _room.player
	_player.scripted = true


func _physics_process(delta: float) -> void:
	if _room.is_building:
		return
	if _grid.region.size == Vector2i.ZERO:
		_build_grid()
	_clock += delta
	if _clock > LENGTH:
		get_tree().quit()
		return
	_player.heal(1.0)
	_repath_left -= delta
	var target := _closest()
	var goal := target.ground if target != null else TdMap.cell_center(_room.map.exit_cell)
	if _repath_left <= 0.0:
		_repath_left = REPATH
		var path := _grid.get_id_path(TdMap.cell_of(_player.ground), TdMap.cell_of(goal))
		_heading = (goal - _player.ground).normalized()
		if path.size() > 2:
			_heading = (TdMap.cell_center(path[1]) - _player.ground).normalized()
	_player.move_direction = _heading
	_player.attack_held = false
	if target == null:
		return
	var gap := target.ground.distance_to(_player.ground)
	_use_skills(target, gap)
	if gap < 70.0:
		_player.look = (target.ground - _player.ground).normalized()
		_player.attack_held = gap < 60.0
		if gap < 42.0:
			_player.move_direction = Vector2.ZERO
		if target.state == TdEnemy.State.WINDUP and target.state_time > target.windup_time - 0.12:
			_player.move_direction = _player.look.orthogonal()
			_player.press_dodge()


## 黑影先鋪、再貼背、最後撒牙，看三招怎麼接。
func _use_skills(target: TdEnemy, gap: float) -> void:
	if _player.state != TdPlayer.State.FREE or not _room.map.has_sight(_player.ground, target.ground):
		return
	_player.look = (target.ground - _player.ground).normalized()
	_player.target_point = target.ground
	if gap < 150.0 and _player.skills[1].cooldown_left <= 0.0:
		_player.press_skill(1)
	elif gap < 140.0 and _player.skills[2].cooldown_left <= 0.0:
		_player.press_skill(2)
	elif gap < 56.0 and _player.skills[0].cooldown_left <= 0.0:
		_player.press_skill(0)


func _build_grid() -> void:
	_grid.region = Rect2i(Vector2i.ZERO, _room.map.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y: int in _room.map.size.y:
		for x: int in _room.map.size.x:
			var cell := Vector2i(x, y)
			_grid.set_point_solid(cell, not _room.map.is_walkable(cell))


## 走路距離最近的敵人。
func _closest() -> TdEnemy:
	var best: TdEnemy = null
	var best_gap := 999999.0
	for enemy: TdEnemy in _room.enemies():
		if not enemy.is_alive():
			continue
		var gap := float(_room.map.distance_at(TdMap.cell_of(enemy.ground))) * TdMap.TILE
		if gap < 96.0:
			gap = enemy.ground.distance_to(_player.ground)
		if gap >= 0.0 and gap < best_gap:
			best = enemy
			best_gap = gap
	return best
