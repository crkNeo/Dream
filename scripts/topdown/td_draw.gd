class_name TdDraw
extends Node2D
## 頭上滾動的號碼球。滾得越來越慢，停下來就開獎。

const SHEET := preload("res://art/fx/ball.png")
const HALO := preload("res://data/ui_halo.tres")
const FRAMES := 12
const CELL := 26.0
const BALL := Color(1.0, 0.82, 0.32)
const RED := Color(0.86, 0.2, 0.22)
const PAPER := Color(1.0, 0.97, 0.88)
## 開完之後號碼還亮多久。
const GLOW := 0.45
const RADIUS := 9.0

var skill: SkillDraw
var target: TdActor
## 按下去時夜班鞋給的加成。
var stride := 0.0
var wait := 1.8
var seen_health := 0.0
var age := 0.0

var _has_opened := false
var _number := 0
## 每顆從不同的號碼開始滾。
var _salt := randi() % 49


func _init() -> void:
	z_index = 2


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	age += delta
	if is_instance_valid(target) and target.is_alive():
		_follow()
		if age >= wait and not _has_opened:
			_has_opened = true
			skill.open(target, maxf(seen_health - target.health, 0.0), stride)
	elif not _has_opened:
		# 還沒開獎就倒了，號碼作廢。
		queue_free()
		return
	# 越滾越慢。
	var part := clampf(age / wait, 0.0, 1.0)
	_number = (int(sqrt(part) * 26.0) * 7 + _salt) % 49 + 1
	if age >= wait + GLOW:
		queue_free()
	queue_redraw()


func _follow() -> void:
	var enemy := target as TdEnemy
	var tall := enemy.tall if enemy != null else 40.0
	position = target.position + Vector2(0, -tall - 24.0)


func _draw() -> void:
	var gone := clampf((age - wait) / GLOW, 0.0, 1.0)
	var grown := minf(age * 8.0, 1.0) * (1.0 + (0.9 * gone if _has_opened else 0.0))
	var solid := 1.0 - gone
	var part := clampf(age / wait, 0.0, 1.0)
	if _has_opened:
		draw_texture_rect(HALO, Rect2(-40, -40, 80, 80), false, Color(BALL, 0.7 * solid))
	else:
		# 外圈跑完一圈就開獎。
		draw_arc(Vector2.ZERO, RADIUS + 4.0, 0.0, TAU, 32, Color(0.1, 0.05, 0.08, 0.7), 3.0)
		draw_arc(Vector2.ZERO, RADIUS + 4.0, -PI * 0.5, -PI * 0.5 + TAU * part, 32, BALL, 1.5)
	# 球上的紅帶跟著滾，和號碼一樣越滾越慢；最後一格是開獎的金球。
	var frame := FRAMES if _has_opened else int(sqrt(part) * 52.0) % FRAMES
	var size := Vector2.ONE * CELL * grown
	draw_texture_rect_region(
		SHEET, Rect2(-size * 0.5, size), Rect2(frame * CELL, 0, CELL, CELL), Color(1, 1, 1, solid)
	)
	var font := ThemeDB.fallback_font
	var words := str(_number)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var at := Vector2(-wide * 0.5, 4)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(PAPER, solid))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(RED, solid))
