extends Node
## 開場時登記按鍵。之後做鍵位設定時，只要改這裡的來源。

## 最近用的是手把，畫面上的按鍵名稱跟著換。
var using_pad := false


func _enter_tree() -> void:
	_add("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add("move_up", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add("move_down", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add("aim_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_add("aim_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_add("aim_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_add("aim_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_add("dodge", [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_add("skill_1", [_mouse(MOUSE_BUTTON_LEFT), _button(JOY_BUTTON_X)])
	_add("skill_2", [_mouse(MOUSE_BUTTON_RIGHT), _button(JOY_BUTTON_Y)])
	_add("skill_3", [_key(KEY_Q), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_add("skill_4", [_key(KEY_E), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_add("swap_skill", [_key(KEY_TAB), _button(JOY_BUTTON_DPAD_UP)])
	_add("interact", [_key(KEY_F), _key(KEY_ENTER), _button(JOY_BUTTON_B)])
	_add("cancel", [_key(KEY_ESCAPE), _button(JOY_BUTTON_BACK)])
	_add("reset_room", [_key(KEY_R)])
	_add("go_arena", [_key(KEY_B)])
	_add("toggle_debug", [_key(KEY_F1)])
	_add("toggle_shake", [_key(KEY_F2)])
	_add("toggle_hitstop", [_key(KEY_F3)])
	_add("toggle_light", [_key(KEY_F4)])
	_add("toggle_flash", [_key(KEY_F5)])


func _input(event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (stick != null and absf(stick.axis_value) > 0.3):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false


func _add(action: StringName, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.3)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func _key(code: Key) -> InputEvent:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _mouse(index: MouseButton) -> InputEvent:
	var event := InputEventMouseButton.new()
	event.button_index = index
	return event


func _button(index: JoyButton) -> InputEvent:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = index
	return event


func _axis(axis: JoyAxis, value: float) -> InputEvent:
	var event := InputEventJoypadMotion.new()
	event.device = -1
	event.axis = axis
	event.axis_value = value
	return event
