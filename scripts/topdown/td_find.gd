class_name TdFind
extends TdActor
## 夢裡隨機出現、可以不理的東西：保險箱、凍住的夢、沒有人的櫃台。這裡是共同部分。

const LOOP_TIME := 1.6

var room: TdRoom
## 這一個的骰子。同一張單、同一種東西，每次進去內容都一樣。
var dice := RandomNumberGenerator.new()
## 提示和小地圖上的顏色。
var tint := HudArt.GOLD

## 站多近按得到。
var reach := 50.0
## 身邊的光。
var aura: TdAura

var _clock := 0.0


## 站到格子中間，那一格不能走。
func settle_in(host: TdRoom, cell: Vector2i, dream_seed: int) -> void:
	room = host
	map = host.map
	dice.seed = hash([dream_seed, get_script().resource_path])
	_pick()
	radius = 14.0
	map.block(cell, true)
	place(TdMap.cell_center(cell))
	position.y += map.drop_at(ground)
	host.world.add_child(self)
	var pages := load("res://art/figures/%s.tres" % look()) as FigureSheet
	dress(pages, host.lights.figure_material(pages, host.theme.atlas != null))
	aim = Vector2.DOWN
	_stock()
	aura = _make_aura()
	add_child(aura)
	# 光在背後，才不會把前面的花紋洗白。光點自己有圖層，還是在前面。
	move_child(aura, 0)


## 用哪一張圖。
func look() -> StringName:
	return &""


## 先決定是哪一種，才知道要用哪張圖。
func _pick() -> void:
	pass


func _make_aura() -> TdAura:
	return TdAura.create(tint, 54.0, 130.0)


## 決定裡面有什麼。
func _stock() -> void:
	pass


## 還有沒有事可做。做完了提示、燈和小地圖上的點都收掉。
func is_waiting() -> bool:
	return false


## 現在為什麼不能按，空的就是可以。
func refusal() -> String:
	return ""


func title() -> String:
	return ""


## 按之前就看得到會發生什麼。
func brief() -> String:
	return ""


func use() -> void:
	pass


func lamp() -> DreamLamp:
	return DreamLamp.create(ground + Vector2(10, 10), 26.0, 92.0, tint, 1.3)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	_clock += delta
	if not is_waiting():
		aura.wanted = 0.0


## 亮、中、暗三個顏色，特效用。
func colors() -> Array[Color]:
	return [tint.lerp(Color.WHITE, 0.7), tint, tint.darkened(0.6)]


func loop_frame(name_of: String) -> void:
	show_frame(name_of, fmod(_clock / LOOP_TIME, 1.0))


## 附近站得下、看得到這裡的地方，用來放跑出來的怪和掉出來的東西。
func spot_around(near: float, far: float) -> Vector2:
	for index: int in 16:
		var at := ground + Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(near, far)
		if map.fits(at, 13.0) and _is_open_to(at):
			return at
	for side: Vector2i in DreamLayout.RING:
		var beside := ground + Vector2(side) * TdMap.TILE
		if map.fits(beside, 13.0):
			return beside
	return room.player.ground


## 自己站的那格走不過去，所以從旁邊那格開始看。
func _is_open_to(at: Vector2) -> bool:
	var edge := ground + (at - ground).normalized() * TdMap.TILE * 1.5
	return map.has_line(edge, at)


func _draw() -> void:
	_draw_shadow()
