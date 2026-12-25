class_name FloatingText
extends Node2D
## 往上飄的傷害數字與提示字。

const LIFETIME := 0.7
## 比最長的一句還寬，不然字會被切掉。
const WIDTH := 240.0

var text := ""
var color := Color.WHITE
var font_size := 12
var age := 0.0
## 合併計算的總傷害。
var total := 0.0
var has_crit := false


func _process(delta: float) -> void:
	age += delta
	if age >= LIFETIME:
		queue_free()
		return
	position.y -= 34.0 * delta * (1.0 - age / LIFETIME)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var alpha := clampf((LIFETIME - age) / 0.25, 0.0, 1.0)
	var at := Vector2(-WIDTH * 0.5, 0)
	draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size, 4, Color(0, 0, 0, alpha)
	)
	draw_string(
		font, at, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size, Color(color, alpha)
	)
