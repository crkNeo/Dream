class_name Hud
extends Control
## 睡意、閃避冷卻、操作提示與調手感用的數值。

const TEXT := Color(0.93, 0.9, 0.84)
const DIM := Color(0.93, 0.9, 0.84, 0.6)
const STATE_NAMES: Array[String] = ["可行動", "揮打", "閃避", "受傷", "驚醒"]

var player: Player
var show_debug := true
var last_hit := 0.0
var combo_damage := 0.0
var dodge_count := 0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var ratio := player.health / player.max_health
	draw_rect(Rect2(12, 12, 164, 12), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(14, 14, 160.0 * ratio, 8), Color(0.55, 0.6, 0.95))
	_write(Vector2(182, 23), "睡意 %d" % ceili(player.health), TEXT)

	var ready_ratio := 1.0
	if player.tuning.dodge_cooldown > 0.0:
		ready_ratio = 1.0 - player.dodge_cooldown_left / player.tuning.dodge_cooldown
	draw_rect(Rect2(12, 28, 84, 6), Color(0, 0, 0, 0.6))
	var bar := Color(0.45, 0.85, 0.7) if ready_ratio >= 1.0 else Color(0.4, 0.45, 0.5)
	draw_rect(Rect2(13, 29, 82.0 * ready_ratio, 4), bar)
	_write(Vector2(102, 36), "閃避", DIM)

	_write(Vector2(12, 350), "A D 移動　空白鍵 閃避　左鍵 揮打（可按住）　R 重來　F1 數值", DIM)
	if show_debug:
		_draw_debug()


func _draw_debug() -> void:
	var state_name := STATE_NAMES[player.state]
	if player.state == Player.State.ATTACK:
		state_name += " 第 %d 段" % (player.step_index + 1)
	var lines: Array[String] = [
		"狀態：%s　%.2f 秒" % [state_name, player.state_time],
		"上一擊：%d　連段累計：%d" % [roundi(last_hit), roundi(combo_damage)],
		"閃過攻擊：%d 次" % dodge_count,
		"F2 震動：%s　F3 停頓：%s" % [_on_off(Feel.shake_enabled), _on_off(Feel.hitstop_enabled)],
		"FPS：%d" % roundi(Engine.get_frames_per_second()),
	]
	draw_rect(Rect2(434, 8, 198, 82), Color(0, 0, 0, 0.45))
	for index: int in lines.size():
		_write(Vector2(442, 23 + index * 15), lines[index], TEXT)


func _on_off(value: bool) -> String:
	return "開" if value else "關"


func _write(at: Vector2, text: String, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
