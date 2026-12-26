class_name TdActor
extends Node2D
## 斜俯視角色的共同部分。ground 是地面座標，position 由它換算。

signal damaged(hit: HitInfo)
signal defeated

const FLASH_TIME := 0.07
const KNOCKBACK_STOP := 900.0
## 彈回來的力道和阻力，大約 0.15 秒彈完。
const SPRING := 900.0
const SPRING_STOP := 30.0
const SHINE_TIME := 0.16
## 把地面上的圓與扇形壓成等距視角。
const GROUND_BASIS := Transform2D(Vector2(1.0, 0.5), Vector2(-1.0, 0.5), Vector2.ZERO)

@export var max_health := 100.0
@export var radius := 9.0

var map: TdMap
var health := 100.0
## 體力最少剩多少。主線的王會停在最後一點。
var least_health := 0.0
var ground := Vector2.ZERO
## 地面座標的方向，長度固定為 1。
var aim := Vector2(1, 0)
var sheet: FigureSheet
var figure: Sprite2D
var action := "idle"
var frame := 0

var _knockback := Vector2.ZERO
var _flash_left := 0.0
## 壓扁拉長多少，會自己彈回來。只動畫面，不動判定。
var _squash := Vector2.ZERO
var _squash_speed := Vector2.ZERO
## 輪廓還亮著幾成，和亮什麼顏色。
var _shine := 0.0
var _shine_tint := Color.WHITE
## 站在馬路上時往下沉幾像素，上下人行道時慢慢變。
var _sink := 0.0


## 撞牆用的半徑。要小於半格，大型敵人才走得過門口。
func wall_radius() -> float:
	return minf(radius, 13.0)


## 換上動作圖。每個角色有自己的材質，閃白和消散才不會互相影響。
func dress(new_sheet: FigureSheet, material_for_sheet: ShaderMaterial) -> void:
	sheet = new_sheet
	if figure == null:
		figure = Sprite2D.new()
		figure.centered = false
		figure.region_enabled = true
		add_child(figure)
	figure.texture = sheet.color
	figure.offset = -sheet.origin
	figure.material = material_for_sheet
	# 地上的東西沒有站著的動作，就用第一個。
	show_frame("idle" if sheet.actions.has("idle") else str(sheet.actions.keys()[0]), 0.0)


func show_frame(new_action: String, progress: float) -> void:
	action = new_action
	frame = sheet.frame_at(action, progress)
	figure.region_rect = sheet.region(action, frame, FigureSheet.direction_of(aim))


func set_effect(effect: StringName, value: float) -> void:
	if figure != null:
		(figure.material as ShaderMaterial).set_shader_parameter(effect, value)


func set_effect_color(effect: StringName, value: Vector3) -> void:
	if figure != null:
		(figure.material as ShaderMaterial).set_shader_parameter(effect, value)


## 壓扁或拉長一下。正的 x 變寬，負的 y 變矮。命中停頓前就要看得到，所以馬上套用。
func squash(amount: Vector2) -> void:
	if figure == null:
		return
	_squash = amount
	_squash_speed = Vector2.ZERO
	figure.scale = Vector2.ONE + _squash


## 輪廓亮一下。
func shine(tint: Color) -> void:
	_shine = 1.0
	_shine_tint = tint
	_show_shine()


## 壓扁和輪廓光馬上回復原狀。
func settle() -> void:
	squash(Vector2.ZERO)
	_shine = 0.0
	_show_shine()


func _show_shine() -> void:
	var power := _shine * (1.0 if Feel.flash_enabled else 0.5)
	set_effect_color(&"shine", Vector3(_shine_tint.r, _shine_tint.g, _shine_tint.b) * power)


func is_alive() -> bool:
	return health > 0.0


func place(at: Vector2) -> void:
	ground = at
	position = (TdMap.to_screen(ground) + Vector2(0, _sink)).round()


func shift(motion: Vector2) -> void:
	place(map.move_circle(ground, motion, wall_radius()) if map != null else ground + motion)


func in_sector(target: TdActor, reach: float, half_angle: float) -> bool:
	var offset := target.ground - ground
	var gap := offset.length()
	if gap > reach + target.radius:
		return false
	if gap <= radius + target.radius:
		return true
	return absf(aim.angle_to(offset)) <= half_angle + asin(minf(target.radius / gap, 1.0))


func receive(hit: HitInfo, direction: Vector2) -> bool:
	if not is_alive():
		return false
	health = maxf(health - hit.amount, least_health)
	_flash_left = FLASH_TIME
	# 命中停頓會凍住動作，閃白要在停頓前就亮。
	set_effect(&"white", 0.8)
	# 弱的擊退不能蓋掉還沒退完的強擊退，不然鈴剛把人震開，當票一爆就停住。
	if hit.knockback >= _knockback.length():
		_knockback = direction * hit.knockback
	damaged.emit(hit)
	if not is_alive():
		defeated.emit()
	return true


func _tick_body(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _shine > 0.0:
		_shine = maxf(_shine - delta / SHINE_TIME, 0.0)
		_show_shine()
	if _squash != Vector2.ZERO:
		_squash_speed -= (_squash * SPRING + _squash_speed * SPRING_STOP) * delta
		_squash += _squash_speed * delta
		if _squash.length() < 0.004 and _squash_speed.length() < 0.1:
			_squash = Vector2.ZERO
		figure.scale = Vector2.ONE + _squash
	var drop := map.drop_at(ground) if map != null else 0.0
	if _sink != drop:
		_sink = move_toward(_sink, drop, delta * 40.0)
		place(ground)
	if _knockback != Vector2.ZERO:
		shift(_knockback * delta)
		_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_STOP * delta)


## 在地面畫扇形。
func draw_sector(on: CanvasItem, to_radius: float, half_angle: float, part: float) -> void:
	on.draw_set_transform_matrix(GROUND_BASIS)
	TdWarning.fan(on, to_radius, half_angle, aim, part, _is_harmless())
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


## 在地面畫一條直線範圍，給衝撞用。
func draw_lane(on: CanvasItem, length: float, half_width: float, part: float) -> void:
	on.draw_set_transform_matrix(GROUND_BASIS)
	TdWarning.lane(on, length, half_width, aim, part, _is_harmless())
	on.draw_set_transform_matrix(Transform2D.IDENTITY)


func _is_harmless() -> bool:
	return false


## 腳底的接觸陰影。
func _draw_shadow() -> void:
	draw_set_transform_matrix(GROUND_BASIS)
	draw_circle(Vector2.ZERO, radius * 0.8, Color(0, 0, 0, 0.4))
	draw_set_transform_matrix(Transform2D.IDENTITY)
