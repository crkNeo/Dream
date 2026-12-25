class_name TdPause
extends Control
## 夢裡的暫停。有的夢停著不動會受傷，總要能停下來接個電話。


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## 暫停中回到別的場景，不能把停住的狀態帶過去。
func _exit_tree() -> void:
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("cancel") or event.is_echo():
		return
	var room := (get_parent() as TdHud).room
	# 換場的白光不等人，那時候不能停。
	if not visible and (room == null or room.is_building or _is_leaving(room)):
		return
	visible = not visible
	get_tree().paused = visible
	get_viewport().set_input_as_handled()


func _is_leaving(room: TdRoom) -> bool:
	return room.story != null and room.story.is_leaving()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.02, 0.02, 0.05, 0.62))
	var font := ThemeDB.fallback_font
	var key := "Back" if InputSetup.using_pad else "Esc"
	var center := HORIZONTAL_ALIGNMENT_CENTER
	draw_string(font, Vector2(0, 172), "暫停", center, 640, 20, TdHud.TEXT)
	draw_string(font, Vector2(0, 196), "按 %s 繼續" % key, center, 640, 12, TdHud.DIM)
