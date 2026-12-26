extends Node
## 手感共用功能：命中停頓與鏡頭震動。兩者都能關閉。

const SHAKE_DECAY := 24.0
const MAX_SHAKE := 10.0
const PUSH_DECAY := 14.0

var hitstop_enabled := true
var shake_enabled := true
## 關掉後，特效的閃光和錯色都會變弱。
var flash_enabled := true

## 用固定更新的次數計時，停頓長度才不會少一格。
var _tick := 0
var _frozen_until := 0
var _shake := 0.0
var _push := Vector2.ZERO


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_tick += 1
	_shake = maxf(_shake - SHAKE_DECAY * delta, 0.0)
	_push = _push.lerp(Vector2.ZERO, minf(PUSH_DECAY * delta, 1.0))


func freeze(seconds: float) -> void:
	# 零秒就是不停，否則會白白停一格。
	if hitstop_enabled and seconds > 0.0:
		var ticks := ceili(seconds * Engine.physics_ticks_per_second - 0.001)
		_frozen_until = maxi(_frozen_until, _tick + ticks)


func is_frozen() -> bool:
	return _tick <= _frozen_until and _frozen_until > 0


func shake(pixels: float) -> void:
	if shake_enabled:
		_shake = minf(maxf(_shake, pixels), MAX_SHAKE)


## 鏡頭往打下去的方向頓一下再彈回來。關掉震動時也不動。
func push(way: Vector2, pixels: float) -> void:
	if shake_enabled and pixels >= _push.length():
		_push = way.normalized() * pixels


func shake_offset() -> Vector2:
	var jitter := Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake) * 0.6)
	return (jitter + _push).round()


func reset() -> void:
	_frozen_until = 0
	_shake = 0.0
	_push = Vector2.ZERO
