class_name ShopPhone
extends Sprite2D
## 櫃台上的老電話。每晚自己響七聲就停，沒有人接。響過幾聲記在 Story.rings。

const RING := 1.5
const PAUSE := 3.4
const CELL := Vector2(48, 40)

## 沒有客人的時候小聲一點。
var is_quiet := false
var _clock := -2.0
var _is_ringing := false
var _is_asked := false
var _bell := AudioStreamPlayer.new()


func _ready() -> void:
	centered = false
	region_enabled = true
	region_rect = Rect2(Vector2.ZERO, CELL)
	_bell.stream = load("res://art/sound/ring.wav") as AudioStream
	_bell.volume_db = -14.0
	add_child(_bell)


## 馬上響一次，對話裡會用到，也算在那七聲裡。
func ring_now() -> void:
	Story.rings += 1
	_clock = 0.0
	_is_asked = true
	# 正好在響的話，也要重新響一次。
	_is_ringing = false


func advance(delta: float) -> void:
	_clock += delta
	if _clock >= RING + PAUSE and Story.rings < _limit():
		_clock = 0.0
	var is_on := _clock >= 0.0 and _clock < RING
	if is_on and not _is_ringing:
		_bell.volume_db = -20.0 if is_quiet else -14.0
		_bell.play()
		if not _is_asked:
			Story.rings += 1
		_is_asked = false
	_is_ringing = is_on
	var frame := 0
	if is_on:
		frame = 1 + int(_clock * 22.0) % 2
	region_rect = Rect2(Vector2(frame * CELL.x, 0), CELL)
	queue_redraw()


## 主線的客人還沒簽票時留兩聲給對話，一整晚才不會超過七聲。
func _limit() -> int:
	var is_waiting := Commission.due() != null and (Story.job == null or not Story.job.is_main)
	return StoryLines.RINGS - (2 if is_waiting else 0)


func is_ringing() -> bool:
	return _is_ringing


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	if not _is_ringing:
		return
	var center := offset + Vector2(24, 12)
	for index: int in 3:
		var part := fposmod(_clock * 1.6 + index / 3.0, 1.0)
		var tint := Color(1.0, 0.82, 0.5, 0.7 * (1.0 - part))
		draw_arc(center, 9.0 + part * 16.0, -PI * 0.86, -PI * 0.14, 14, tint, 1.0)
