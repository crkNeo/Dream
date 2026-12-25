class_name TdFarLight
extends Node2D
## 夢的遠處有一點很小的光，在通往最深處的方向。走近就不見，過一會兒又在更遠的地方。
## 沒有人提起它。只有主線的夢才有，王的場地沒有。

## 離主角多遠（畫面上的像素）。上下比較窄，才不會跑到畫面外。
const GAP := Vector2(250, 120)
const TOO_CLOSE := 75.0
const TOO_FAR := 380.0
const REST := 5.0
const FADE_IN := 1.2
## 走近時一下就不見，追不到。
const FADE_OUT := 0.3
const LIFT := 15.0

var room: TdRoom
## 看得見多少。
var shown := 0.0

var _wait := 2.0
var _is_leaving := true
var _clock := 0.0
var _glow := DreamGlow.new()


static func create(host: TdRoom, glow: ShaderMaterial) -> TdFarLight:
	var light := TdFarLight.new()
	light.room = host
	light._glow.material = glow
	return light


func _init() -> void:
	# 在霧前面，不然看不到；在傷害數字後面。
	z_index = 4
	_glow.lift = LIFT
	_glow.reach = 17.0
	add_child(_glow)
	_show()


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if room.is_arena:
		visible = false
		return
	_clock += delta
	var gap := position.distance_to(room.player.position)
	if not _is_leaving and (gap < TOO_CLOSE or gap > TOO_FAR):
		_is_leaving = true
		_wait = REST
	if _is_leaving:
		shown = move_toward(shown, 0.0, delta / FADE_OUT)
	else:
		shown = move_toward(shown, 1.0, delta / FADE_IN)
	if _is_leaving and shown <= 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_move_ahead()
	_show()


## 站到主角和最深處之間、畫面的邊上。已經快到最深處就不再出現。
func _move_ahead() -> void:
	var toward := room.exit_marker.position - room.player.position
	if toward.length() < GAP.x + TOO_CLOSE:
		_wait = REST
		return
	var way := toward.normalized()
	position = (room.player.position + way * minf(
		GAP.x / maxf(absf(way.x), 0.01), GAP.y / maxf(absf(way.y), 0.01)
	)).round()
	_is_leaving = false


func _show() -> void:
	# 提在手上走路的那種晃法。
	_glow.position = Vector2(sin(_clock * 2.1) * 1.5, absf(sin(_clock * 2.1)) * -1.5)
	_glow.color = Color(1.0, 0.78, 0.42) * (0.75 * shown * (0.9 + 0.1 * sin(_clock * 9.0)))
	_glow.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var flame := Rect2(_glow.position + Vector2(-1, -LIFT - 1), Vector2(2, 3))
	draw_rect(flame, Color(1.0, 0.95, 0.8, shown))
