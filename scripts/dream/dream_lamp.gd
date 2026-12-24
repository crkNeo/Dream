class_name DreamLamp
extends RefCounted
## 一盞燈。

enum Flicker { STEADY, SWAY, DYING, RINGING, SCREEN }
## 往四周照、從朝下方那面的窗照出來、從朝右下那面的窗照出來、有燈罩只往下照。
enum Kind { ROUND, WINDOW_Y, WINDOW_X, SHADED }

var ground := Vector2.ZERO
var height := 20.0
var radius := 100.0
var color := Color(1.0, 0.64, 0.3)
var energy := 1.0
var flicker := Flicker.STEADY
var phase := 0.0
var kind := Kind.ROUND
## 窗的半寬與半高。
var pane := Vector2.ZERO
## 剩下幾秒。負的代表一直亮。
var life := -1.0
var full_life := 1.0
var glow: Node2D


static func create(
	at: Vector2, lift: float, reach: float, tint: Color, power: float, mode := Flicker.STEADY
) -> DreamLamp:
	var lamp := DreamLamp.new()
	lamp.ground = at
	lamp.height = lift
	lamp.radius = reach
	lamp.color = tint
	lamp.energy = power
	lamp.flicker = mode
	lamp.phase = at.x * 0.37 + at.y * 0.61
	return lamp


func power_at(time: float) -> float:
	match flicker:
		Flicker.SWAY:
			return 0.97 + 0.03 * sin(time * 11.0 + phase)
		Flicker.DYING:
			var beat := sin(time * 7.3 + phase) * sin(time * 3.1 + phase * 2.0) * sin(time * 23.0)
			return 0.14 if beat > 0.22 else 1.0
		Flicker.RINGING:
			# 響兩聲、停一下，和老電話同一個節奏。
			var beat := fmod(time, 4.0)
			var rings := beat < 0.45 or (beat > 0.75 and beat < 1.2)
			return 0.75 + 0.45 * absf(sin(time * 34.0)) if rings else 0.5
		Flicker.SCREEN:
			# 有人整晚開著電視。
			return 0.7 + 0.3 * sin(time * 5.3 + phase) * sin(time * 13.7)
	return clampf(life / full_life, 0.0, 1.0) if life >= 0.0 else 1.0
