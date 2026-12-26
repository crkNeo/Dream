class_name DreamScenery
extends RefCounted
## 把地圖佈置成場景：房子、樹、路燈、車、圍籬和地上的小東西，順便放燈和擋光的形狀。

const TILE := 32.0
## 一格分成 8×8 小格記錄擋光的頂高與底高。
const PARTS := 8
const GLOW := preload("res://shaders/dream_glow.gdshader")
const SCREEN := Color(0.4, 0.6, 1.0)
const PORCH := Color(1.0, 0.62, 0.28)
const ROAD := 1
const LOT := 2
const GRASS := 3
const BRICK := 4
const SAND := 5
const WALK := 6
## 單格的東西依地面材質挑選。名稱是圖集裡的位置，每張地圖長得不一樣：醫院的 bench 是候診椅。
const SINGLES := {
	SAND: ["slide", "swing", "horse"],
	GRASS: ["bench", "bush_1", "bush_0"],
	LOT: ["barrier", "crates", "bins"],
	BRICK: ["bins", "crates"],
}
const SINGLES_ELSE: Array[String] = ["bins", "mailbox", "hydrant", "bench", "sign"]
const MAX_HOPSCOTCH := 2
## 一張地圖裡，地上留下幾樣和那一晚有關的東西。
const MAX_TRACES := 4
## 每種大小的房子有幾款。
const HOUSE_KINDS := 5

var _atlas: DreamAtlas
var _street := Color.WHITE
var _window := Color.WHITE
var _layout: DreamLayout
var _lights: DreamLights
var _world: Node2D
var _player: TdPlayer
var _blocks: Image
var _block_source: Image
var _glow_material := glow_material()
var _car_cells: Dictionary[Vector2i, bool] = {}
var _islands: Array[Vector2i] = []
var _has_booth := false
var _hopscotch := 0
## 可以放紙的格子，最後才從起點到出口平均挑。
var _traces: Array[Vector2i] = []
var _wears_out := false
## 沒有的話是 (-1, -1)。
var _relic := Vector2i(-1, -1)


func build(
	layout: DreamLayout, theme: DreamTheme, lights: DreamLights, world: Node2D, player: TdPlayer
) -> void:
	_atlas = theme.atlas
	_street = theme.street
	_window = theme.window
	_wears_out = theme.wears_out
	_layout = layout
	_lights = lights
	_world = world
	_player = player
	_block_source = _atlas.blocks.get_image()
	if _block_source.is_compressed():
		_block_source.decompress()
	_block_source.convert(Image.FORMAT_RGBA8)
	_blocks = Image.create_empty(
		layout.size.x * PARTS, layout.size.y * PARTS, false, Image.FORMAT_RGBA8
	)
	for car: Vector3i in layout.cars:
		for offset: Vector2i in DreamLayout.CAR:
			_car_cells[Vector2i(car.x, car.y) + offset] = true

	_relic = layout.relic_cell
	var houses: Array[Rect2i] = layout.houses
	var lamps: Array[DreamLamp] = []
	for house: Rect2i in houses:
		lamps.append_array(_place_house(house))
	for car: Vector3i in layout.cars:
		var at := Vector2(car.x, car.y)
		if _surface_at(Vector2i(car.x, car.y)) == SAND:
			# 遊樂場裡這塊空間放溜滑梯和鞦韆，不停車。
			_put("slide", at + Vector2(0.8, 0.6), true)
			_put("swing", at + Vector2(1.15, 1.5), true)
			continue
		var color := posmod(car.x * 5 + car.y * 3, 4)
		_put("car_%d_%d" % [car.z, color], at + Vector2.ONE, true)
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			var cell := Vector2i(x, y)
			if not _car_cells.has(cell):
				lamps.append_array(_place_cell(cell))
	_place_traces()

	_blocks.convert(Image.FORMAT_RG8)
	_lights.begin(_atlas, _cell_image(), _blocks)
	for lamp: DreamLamp in lamps:
		_lights.add(lamp)


func _place_traces() -> void:
	var start := _layout.start_cell
	_traces.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(start) < b.distance_squared_to(start))
	var count := mini(MAX_TRACES, _traces.size())
	for index: int in count:
		var cell := _traces[int((index + 0.5) * _traces.size() / count)]
		_put_flat("trace", Vector2(cell) + Vector2(0.5, 0.5))


static func glow_material() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = GLOW
	return made


## 最深處只屬於這位客人的那樣東西，前面有一排濕腳印。
func _place_relic(center: Vector2) -> DreamLamp:
	_put("relic", center, false)
	var prints := DreamPrints.new()
	prints.from = Vector2(_layout.exit_cell) * TILE + Vector2(TILE, TILE) * 0.5
	prints.to = center * TILE
	prints.from = prints.from.move_toward(prints.to, 20.0)
	prints.to = prints.to.move_toward(prints.from, 16.0)
	prints.position = Vector2(0, _drop_at(Vector2i(center)))
	_world.add_child(prints)
	var at := center * TILE + Vector2(10, 10)
	return DreamLamp.create(at, 26.0, 105.0, Color(1.0, 0.76, 0.42), 1.5)


func _place_house(house: Rect2i) -> Array[DreamLamp]:
	var lamps: Array[DreamLamp] = []
	var part := _house_name(house)
	if not _atlas.has_part(part):
		push_warning("圖集裡沒有 %s" % part)
		return lamps
	_put(part, Vector2(house.position), true)
	var corner := Vector2(house.position) * TILE
	var far := Vector2(house.end) * TILE
	var index := 0
	for window: Array in _atlas.lit.get(part, []):
		var faces_y: bool = window[0] == 1
		var along: float = window[1]
		var at := Vector2(corner.x + along, far.y + 2.5)
		if not faces_y:
			at = Vector2(far.x + 2.5, corner.y + along)
		var is_screen := posmod(house.position.x * 3 + index * 5, 7) == 0
		var half: float = window[4] * 0.5
		var lift: float = window[2] + half
		var lamp := DreamLamp.create(at, lift, 150.0, SCREEN if is_screen else _window, 2.3)
		lamp.flicker = DreamLamp.Flicker.SCREEN if is_screen else DreamLamp.Flicker.STEADY
		lamp.kind = DreamLamp.Kind.WINDOW_Y if faces_y else DreamLamp.Kind.WINDOW_X
		lamp.pane = Vector2(window[3], half)
		_add_glow(lamp, at, lift, 24.0, _window.lightened(0.15), 0.07)
		lamps.append(lamp)
		index += 1
	for porch: Array in _atlas.porch.get(part, []):
		var along: float = porch[1]
		var at := Vector2(corner.x + along, far.y + 7.0)
		if porch[0] != 1:
			at = Vector2(far.x + 7.0, corner.y + along)
		var lamp := DreamLamp.create(at, 41.0, 80.0, PORCH, 1.0, DreamLamp.Flicker.SWAY)
		_add_glow(lamp, at, 41.0, 16.0, Color(1.0, 0.75, 0.45), 0.22)
		lamps.append(lamp)
	return lamps


func _house_name(house: Rect2i) -> String:
	var kind := posmod(house.position.x * 7 + house.position.y * 13, HOUSE_KINDS)
	if _wears_out:
		var start := Vector2(_layout.start_cell)
		var far := start.distance_to(house.get_center())
		kind = clampi(roundi(far / start.distance_to(_layout.exit_cell) * 4.0), 0, HOUSE_KINDS - 1)
	return "house_%dx%d_%d" % [house.size.x, house.size.y, kind]


func _place_cell(cell: Vector2i) -> Array[DreamLamp]:
	var lamps: Array[DreamLamp] = []
	var center := Vector2(cell) + Vector2(0.5, 0.5)
	var pick := cell.x * 91 + cell.y * 17
	match _layout.type_at(cell):
		DreamLayout.TREE:
			_put("tree_%d" % posmod(pick, 3), center, true)
		DreamLayout.LAMP:
			lamps.append(_place_street_lamp(center, posmod(pick, 6) == 1))
		DreamLayout.LOW:
			if cell == _relic:
				lamps.append(_place_relic(center))
				return lamps
			var marking: String = _layout.single_places.get(cell, "")
			if marking == "crosswalk" and not _has_booth:
				_has_booth = true
				lamps.append(_place_booth(center))
			elif marking == "bench":
				_put("bench", center, false)
			else:
				var choices: Array = SINGLES.get(_surface_at(cell), SINGLES_ELSE)
				var part: String = choices[posmod(pick, choices.size())]
				_put(part, center, part in ["slide", "swing"])
		DreamLayout.FLOOR:
			_place_fence(cell, center)
			_place_details(cell, center, pick)
		DreamLayout.VOID:
			_place_island(cell, center, pick)
	return lamps


func _place_street_lamp(center: Vector2, is_dying: bool) -> DreamLamp:
	_put("lamp", center, false)
	# 燈泡在燈桿右上方，換算回地面座標。
	var at := center * TILE + Vector2(12.5, -12.5)
	var mode := DreamLamp.Flicker.DYING if is_dying else DreamLamp.Flicker.SWAY
	var lamp := DreamLamp.create(at, 66.0, 250.0, _street, 2.7, mode)
	lamp.kind = DreamLamp.Kind.SHADED
	_add_glow(lamp, at, 67.0, 30.0, _street.lightened(0.35), 0.36)
	return lamp


## 一直響、沒有人接的東西：電話亭、護理站的呼叫鈴、門鈴。
func _place_booth(center: Vector2) -> DreamLamp:
	_put("booth", center, true)
	var at := center * TILE
	var lamp := DreamLamp.create(
		at + Vector2(18, 18), 38.0, 170.0, Color(1.0, 0.3, 0.2), 2.6, DreamLamp.Flicker.RINGING
	)
	_add_glow(lamp, at, 46.0, 44.0, Color(1.0, 0.45, 0.3), 0.22)
	return lamp


func _place_fence(cell: Vector2i, center: Vector2) -> void:
	if _layout.fenced[_layout.index_of(cell)] != 1:
		return
	var chance := _chance(cell, 7349, 9151, 31)
	if _layout.type_at(cell + Vector2i(0, -1)) == DreamLayout.VOID:
		_put("fence_0_%d" % (1 if chance < 0.2 else 0), center, false)
	if _layout.type_at(cell + Vector2i(-1, 0)) == DreamLayout.VOID:
		_put("fence_1_%d" % (1 if chance > 0.8 else 0), center, false)


## 不擋路的小東西：草叢、落葉、人孔蓋、粉筆畫。
func _place_details(cell: Vector2i, center: Vector2, pick: int) -> void:
	var kind := _surface_at(cell)
	var first := _chance(cell, 3571, 6131, 17)
	var second := _chance(cell, 7349, 9151, 31)
	var marking := _layout.markings[_layout.index_of(cell)]
	if _relic.x >= 0 and second > 0.93 and marking == 0 and _is_open(cell, 1):
		_traces.append(cell)
	elif kind == ROAD and first < 0.03 and marking == 0:
		_put_flat("manhole", center)
	elif kind == ROAD and first < 0.09 and _is_near(cell, 1, _is_walk):
		_put_flat("grate", center)
	elif kind == WALK and first < 0.05 and _hopscotch < MAX_HOPSCOTCH and _is_open(cell, 2):
		_hopscotch += 1
		_put_flat("hopscotch", center)
	elif kind == WALK and first > 0.985 and _is_open(cell, 1):
		_put_flat("chalk", center)
	elif first > 0.985 and kind != GRASS and kind != SAND:
		_put_flat("paper", center)
	elif first > (0.55 if _is_near(cell, 2, _is_tree) else 0.87):
		_put_flat("litter_%d" % posmod(pick, 3), center)
	var has_tuft := kind == GRASS and second < 0.45
	if kind in [BRICK, WALK] and second < 0.1 and not _is_open(cell, 1):
		has_tuft = true
	if has_tuft:
		var shift := Vector2(0.15 + fmod(second * 1.3, 0.7), 0.15 + fmod(second * 7.7, 0.7))
		_put("tuft_%d" % posmod(pick, 4), Vector2(cell) + shift, false)


## 漂在夢外面的碎塊。
func _place_island(cell: Vector2i, center: Vector2, pick: int) -> void:
	if _chance(cell, 7349, 9151, 31) >= 0.09:
		return
	if _is_near(cell, 2, _is_land) or not _is_near(cell, 5, _is_land):
		return
	for other: Vector2i in _islands:
		if absi(cell.x - other.x) + absi(cell.y - other.y) <= 7:
			return
	_islands.append(cell)
	for sprite: DreamSprite in _put("island_%d" % posmod(pick, 3), center, false):
		sprite.position.y += 18.0
		sprite.floats = true


## fades 為真的東西擋住主角時會變透明。
func _put(part: String, at: Vector2, fades: bool) -> Array[DreamSprite]:
	var group: Array[DreamSprite] = []
	var drop := Vector2(0, _drop_at(Vector2i(at.floor())))
	for slice: Array in _atlas.parts[part]:
		var sprite := _make_sprite(slice)
		sprite.position = TdMap.to_screen((at + Vector2(slice[6], slice[7])) * TILE) + drop
		group.append(sprite)
	group[0].spot = at * TILE
	group[0].kind = part
	group[0].group = group
	if fades:
		group[0].watch = _player
	for sprite: DreamSprite in group:
		_world.add_child(sprite)
	_mark_block(part, at)
	return group


## 貼在地上的東西，永遠畫在同一格的角色後面。
func _put_flat(part: String, at: Vector2) -> void:
	var sprite := _make_sprite(_atlas.parts["decal_" + part][0])
	sprite.position = TdMap.to_screen(at * TILE) + Vector2(0, _drop_at(Vector2i(at.floor())))
	# 和地面同一層。黑影在上一層，攻擊預告再上一層。
	sprite.z_index = -3
	_world.add_child(sprite)


func _make_sprite(slice: Array) -> DreamSprite:
	var sprite := DreamSprite.new()
	sprite.texture = _atlas.albedo
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
	sprite.offset = Vector2(slice[4], slice[5])
	sprite.material = _lights.sprite_material
	return sprite


## 把物件從正上方看的高度蓋到整張地圖的影子圖上。
func _mark_block(part: String, at: Vector2) -> void:
	if not _atlas.block_parts.has(part):
		return
	var area: Array = _atlas.block_parts[part]
	var from := Vector2i((at * PARTS).round()) + Vector2i(area[4], area[5])
	_blocks.blend_rect(_block_source, Rect2i(area[0], area[1], area[2], area[3]), from)


func _add_glow(
	lamp: DreamLamp, at: Vector2, lift: float, reach: float, color: Color, power: float
) -> void:
	var glow := DreamGlow.new()
	glow.position = TdMap.to_screen(at) + Vector2(0, 1)
	glow.lift = lift
	glow.reach = reach
	glow.color = color * power
	glow.material = _glow_material
	_world.add_child(glow)
	lamp.glow = glow


func _cell_image() -> Image:
	var image := Image.create_empty(_layout.size.x, _layout.size.y, false, Image.FORMAT_RGBA8)
	for y: int in _layout.size.y:
		for x: int in _layout.size.x:
			var index := _layout.index_of(Vector2i(x, y))
			var kind := _layout.surfaces[index]
			var mark := _layout.markings[index]
			image.set_pixel(x, y, Color8(kind, mark, 0, 255))
	return image


func _surface_at(cell: Vector2i) -> int:
	return _layout.surfaces[_layout.index_of(cell)] if _layout.is_inside(cell) else 0


func _drop_at(cell: Vector2i) -> float:
	return TdMap.CURB if _surface_at(cell) in [ROAD, LOT] else 0.0


## 每格固定的 0 到 1，同一張地圖每次都長一樣。
static func _chance(cell: Vector2i, a: int, b: int, c: int) -> float:
	return posmod(cell.x * a + cell.y * b + cell.x * cell.y * c, 1000) / 1000.0


func _is_near(cell: Vector2i, reach: int, test: Callable) -> bool:
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			if test.call(cell + Vector2i(x, y)):
				return true
	return false


## 四周 reach 格內都是空的地面。
func _is_open(cell: Vector2i, reach: int) -> bool:
	return not _is_near(cell, reach, _is_not_floor)


func _is_not_floor(cell: Vector2i) -> bool:
	return _layout.type_at(cell) != DreamLayout.FLOOR


func _is_land(cell: Vector2i) -> bool:
	return _layout.type_at(cell) != DreamLayout.VOID


func _is_tree(cell: Vector2i) -> bool:
	return _layout.type_at(cell) == DreamLayout.TREE


func _is_walk(cell: Vector2i) -> bool:
	return _surface_at(cell) == WALK
