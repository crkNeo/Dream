class_name TdRuleForetold
extends TdRule
## Oscar 夢的規則：地上先出現你倒下的影子，然後事情才來。影子出現的地方，過一下會有東西掉下來。

const LEAD := 1.5
const REACH := 38.0
const HARM := 13.0
## 東西最後這麼久才從上面掉進畫面。
const FALL := 0.28
const HIGH := 210.0
const SHADE := Color(0.02, 0.01, 0.05, 0.86)
const SIGN := Color(0.86, 0.62, 0.22)

var _seen: TdHazard
var _shadow := Sprite2D.new()
var _dust_left := false


func _ready() -> void:
	# 影子躺在預告上面、人的下面，才看得出來那是自己。
	_shadow.z_index = 2
	_shadow.centered = false
	_shadow.region_enabled = true
	_shadow.modulate = SHADE
	_shadow.visible = false
	add_child(_shadow)


func _come() -> void:
	var player := room.player
	_seen = _mark(TdHazard.Shape.CIRCLE, player.ground, REACH, HARM, LEAD)
	_dust_left = true
	_shadow.position = _spot(player.ground)
	if player.sheet != null:
		_shadow.texture = player.sheet.color
		var side := FigureSheet.direction_of(player.aim)
		_shadow.region_rect = player.sheet.region("down", player.sheet.frame_at("down", 1.0), side)
		_shadow.offset = player.figure.offset
	_seen.burst.connect(_on_landed)


func _on_landed(mark: TdHazard) -> void:
	room.effects.dust(mark.ground, 16)
	Feel.shake(2.0)
	_seen = null


func _tick(_delta: float) -> void:
	_shadow.visible = is_instance_valid(_seen) and not _seen.is_queued_for_deletion()
	if _shadow.visible:
		_shadow.modulate.a = SHADE.a * clampf(_seen.age * 5.0, 0.0, 1.0)


## 掉下來的是一塊寫好號碼的招牌。
func _draw() -> void:
	if not is_instance_valid(_seen) or _seen.windup - _seen.age > FALL:
		return
	var part := 1.0 - (_seen.windup - _seen.age) / FALL
	var at := _spot(_seen.ground) + Vector2(0, -HIGH * (1.0 - part * part))
	draw_set_transform(at.round(), 0.3 - part * 0.3)
	draw_rect(Rect2(-22, -20, 44, 20), Color(0.1, 0.07, 0.05))
	draw_rect(Rect2(-20, -18, 40, 16), SIGN)
	for index: int in 5:
		draw_rect(Rect2(-17 + index * 7, -13, 5, 6), Color(0.2, 0.1, 0.05))
	draw_set_transform(Vector2.ZERO)
