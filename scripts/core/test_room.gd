class_name TestRoom
extends Node2D
## 手感測試房：一個沙包、兩個會攻擊的敵人。

const FLOOR_Y := 280.0
const ROOM_WIDTH := 1280.0
const EDGE := 24.0
const START_X := 260.0
const RESPAWN_TIME := 2.0
const COMBO_RESET := 1.2

var _respawns: Dictionary[Enemy, float] = {}
var _down_time := 0.0
var _since_hit := 0.0

@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera
@onready var hud: Hud = $Ui/Hud


func _ready() -> void:
	Feel.reset()
	hud.player = player
	player.position = Vector2(START_X, FLOOR_Y)
	player.min_x = EDGE
	player.max_x = ROOM_WIDTH - EDGE
	player.damaged.connect(_on_player_damaged)
	player.dodged_attack.connect(_on_player_dodged)
	player.attack_landed.connect(_on_attack_landed)
	for enemy: Enemy in enemies():
		enemy.min_x = EDGE
		enemy.max_x = ROOM_WIDTH - EDGE
		enemy.defeated.connect(_on_enemy_defeated.bind(enemy))
	camera.position = _camera_target()
	camera.reset_smoothing()


func enemies() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in $Enemies.get_children():
		var enemy := node as Enemy
		if enemy != null:
			found.append(enemy)
	return found


func reset_room() -> void:
	Feel.reset()
	_respawns.clear()
	_down_time = 0.0
	player.revive_at(START_X)
	for enemy: Enemy in enemies():
		enemy.respawn()
	hud.combo_damage = 0.0
	hud.last_hit = 0.0
	hud.dodge_count = 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("reset_room"):
		reset_room()
	elif event.is_action_pressed("toggle_debug"):
		hud.show_debug = not hud.show_debug
	elif event.is_action_pressed("toggle_shake"):
		Feel.shake_enabled = not Feel.shake_enabled
	elif event.is_action_pressed("toggle_hitstop"):
		Feel.hitstop_enabled = not Feel.hitstop_enabled


func _physics_process(delta: float) -> void:
	_since_hit += delta
	if _since_hit > COMBO_RESET:
		hud.combo_damage = 0.0

	for enemy: Enemy in _respawns.keys():
		_respawns[enemy] -= delta
		if _respawns[enemy] <= 0.0:
			_respawns.erase(enemy)
			enemy.respawn()

	if player.state == Player.State.DOWN:
		_down_time += delta
		if _down_time >= 1.5:
			reset_room()


func _process(delta: float) -> void:
	camera.position = camera.position.lerp(_camera_target(), 1.0 - exp(-8.0 * delta))
	camera.offset = Feel.shake_offset()


func _camera_target() -> Vector2:
	var x := clampf(player.position.x + player.facing * 30.0, 320.0, ROOM_WIDTH - 320.0)
	return Vector2(x, 180.0)


func _on_attack_landed(target: Actor, hit: HitInfo) -> void:
	_since_hit = 0.0
	hud.last_hit = hit.amount
	hud.combo_damage += hit.amount
	var color := Color(1.0, 0.8, 0.35) if hit.is_crit else Color.WHITE
	var mark := "！" if hit.is_crit else ""
	_pop(target, "%d%s" % [roundi(hit.amount), mark], color, 16 if hit.is_crit else 12)


func _on_player_damaged(hit: HitInfo) -> void:
	_pop(player, "-%d" % roundi(hit.amount), Color(1.0, 0.45, 0.45), 12)


func _on_player_dodged() -> void:
	hud.dodge_count += 1
	_pop(player, "閃過", Color(0.5, 0.95, 0.8), 12)


func _on_enemy_defeated(enemy: Enemy) -> void:
	_respawns[enemy] = RESPAWN_TIME


func _pop(target: Actor, text: String, color: Color, font_size: int) -> void:
	var label := FloatingText.new()
	label.text = text
	label.color = color
	label.font_size = font_size
	label.position = target.position + Vector2(randf_range(-8, 8), -target.body_size.y - 14.0)
	add_child(label)


func _draw() -> void:
	for index: int in 9:
		var x := 60.0 + index * 150.0
		draw_rect(Rect2(x, 90, 54, 86), Color(0.1, 0.1, 0.18))
		draw_rect(Rect2(x + 4, 94, 21, 78), Color(0.15, 0.17, 0.3))
		draw_rect(Rect2(x + 29, 94, 21, 78), Color(0.15, 0.17, 0.3))
	draw_rect(Rect2(-200, FLOOR_Y, ROOM_WIDTH + 400, 100), Color(0.13, 0.11, 0.17))
	draw_rect(Rect2(-200, FLOOR_Y, ROOM_WIDTH + 400, 2), Color(0.4, 0.34, 0.45))
	# 每 32 像素一格，方便看移動與閃避的距離。
	for tile: int in 41:
		draw_rect(Rect2(tile * 32.0, FLOOR_Y + 2, 1, 6), Color(0.4, 0.34, 0.45, 0.6))
