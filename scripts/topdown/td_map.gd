class_name TdMap
extends Node2D
## 斜俯視的夢境地圖：保管地形、碰撞、視線與尋路，並畫出地面。
## 邏輯都在「地面座標」計算，畫面用 2:1 等距投影。

const TILE := 32.0
const SIGHT := 8
const SIDES := DreamLayout.SIDES
## 馬路比人行道低幾像素，和 dream_ground.gdshader 一致。
const CURB := 3.0

var size := Vector2i.ZERO
var start_cell := Vector2i.ZERO
var exit_cell := Vector2i.ZERO
var centers: Dictionary[StringName, Vector2i] = {}
## 地圖正中間，地面座標。
var center: Vector2:
	get:
		return Vector2(size) * TILE * 0.5
var seen := PackedByteArray()

var _theme: DreamTheme
var _cells := PackedByteArray()
var _surfaces := PackedByteArray()
var _planks: Dictionary[Vector2i, bool] = {}
var _distance := PackedInt32Array()


static func to_screen(ground: Vector2) -> Vector2:
	return Vector2(ground.x - ground.y, (ground.x + ground.y) * 0.5)


static func to_ground(screen: Vector2) -> Vector2:
	return Vector2(screen.y + screen.x * 0.5, screen.y - screen.x * 0.5)


static func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


static func cell_of(ground: Vector2) -> Vector2i:
	return Vector2i((ground / TILE).floor())


## ground 有給就用光影著色器畫地面，沒有就畫灰模。
func apply(layout: DreamLayout, theme: DreamTheme, ground: ShaderMaterial = null) -> void:
	material = ground
	_theme = theme
	size = layout.size
	_cells = layout.cells.duplicate()
	_planks = layout.planks.duplicate()
	# 灰模沒有高低，只有正式場景的馬路比較低。
	_surfaces = layout.surfaces.duplicate() if ground != null else PackedByteArray()
	start_cell = layout.start_cell
	exit_cell = layout.exit_cell
	centers = layout.centers.duplicate()
	seen = PackedByteArray()
	seen.resize(_cells.size())
	_distance = PackedInt32Array()
	_distance.resize(_cells.size())
	_distance.fill(-1)
	reveal(cell_center(start_cell))
	queue_redraw()


func type_at(cell: Vector2i) -> int:
	return _cells[_index(cell)] if _inside(cell) else DreamLayout.VOID


func is_walkable(cell: Vector2i) -> bool:
	return type_at(cell) == DreamLayout.FLOOR


## 場上臨時多出來的東西擋住一格，拿走就恢復。
func block(cell: Vector2i, is_blocked: bool) -> void:
	if _inside(cell):
		_cells[_index(cell)] = DreamLayout.LOW if is_blocked else DreamLayout.FLOOR


## 這裡的路面比人行道低多少。
func drop_at(at: Vector2) -> float:
	var cell := cell_of(at)
	if _surfaces.is_empty() or not _inside(cell):
		return 0.0
	return CURB if _surfaces[_index(cell)] in [1, 2] else 0.0


func floor_count() -> int:
	return _cells.count(DreamLayout.FLOOR)


func fits(at: Vector2, radius: float) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not is_walkable(cell_of(at + corner * radius)):
			return false
	return true


## 分開檢查兩個方向，撞到障礙時會沿著邊滑。
func move_circle(from: Vector2, motion: Vector2, radius: float) -> Vector2:
	var at := from
	var parts := maxi(1, ceili(motion.length() / (TILE * 0.25)))
	var piece := motion / parts
	for index: int in parts:
		if fits(at + Vector2(piece.x, 0.0), radius):
			at.x += piece.x
		if fits(at + Vector2(0.0, piece.y), radius):
			at.y += piece.y
	return at


## 兩點之間能不能直線走過去。
func has_line(from: Vector2, to: Vector2) -> bool:
	var parts := maxi(1, ceili(from.distance_to(to) / 8.0))
	for index: int in parts + 1:
		if not is_walkable(cell_of(from.lerp(to, float(index) / parts))):
			return false
	return true


## 兩點之間有沒有被房子擋住。樹、車和地面的缺口不擋視線。
func has_sight(from: Vector2, to: Vector2) -> bool:
	var parts := maxi(1, ceili(from.distance_to(to) / 8.0))
	for index: int in parts + 1:
		if type_at(cell_of(from.lerp(to, float(index) / parts))) == DreamLayout.BUILDING:
			return false
	return true


## 從目標往外算每格的步數，敵人照著變小的方向走就能繞過障礙。
func update_distance(target: Vector2) -> void:
	_distance.fill(-1)
	var first := cell_of(target)
	if not is_walkable(first):
		return
	_distance[_index(first)] = 0
	var queue: Array[Vector2i] = [first]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for step: Vector2i in SIDES:
			var next := cell + step
			if is_walkable(next) and _distance[_index(next)] < 0:
				_distance[_index(next)] = _distance[_index(cell)] + 1
				queue.append(next)


func distance_at(cell: Vector2i) -> int:
	return _distance[_index(cell)] if _inside(cell) else -1


func path_direction(from: Vector2) -> Vector2:
	var cell := cell_of(from)
	var best := cell
	var best_distance := distance_at(cell)
	for step: Vector2i in SIDES:
		var value := distance_at(cell + step)
		if value >= 0 and (best_distance < 0 or value < best_distance):
			best = cell + step
			best_distance = value
	return (cell_center(best) - from).normalized()


func reveal(ground: Vector2) -> void:
	var center := cell_of(ground)
	for y: int in range(-SIGHT, SIGHT + 1):
		for x: int in range(-SIGHT, SIGHT + 1):
			var cell := center + Vector2i(x, y)
			if x * x + y * y <= SIGHT * SIGHT and _inside(cell):
				seen[_index(cell)] = 1


func is_seen(cell: Vector2i) -> bool:
	return _inside(cell) and seen[_index(cell)] == 1


func explored_ratio() -> float:
	var found := 0
	for index: int in _cells.size():
		if _cells[index] == DreamLayout.FLOOR and seen[index] == 1:
			found += 1
	return float(found) / maxf(floor_count(), 1.0)


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x


func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


# --- 地面 -----------------------------------------------------------------


## 整張地面合成一批三角形，一次畫完，不會每格都多一次繪圖。
func _draw() -> void:
	if _cells.is_empty():
		return
	if material != null:
		# 四周多畫一圈，讓底下的霧蓋滿畫面。
		var left := -size.y * TILE - 500.0
		var width := (size.x + size.y) * TILE + 1000.0
		draw_rect(Rect2(left, -400, width, width * 0.5 + 400.0), Color.WHITE)
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for layer: int in size.x + size.y - 1:
		for x: int in range(maxi(0, layer - size.y + 1), mini(layer, size.x - 1) + 1):
			var cell := Vector2i(x, layer - x)
			if type_at(cell) != DreamLayout.VOID:
				_add_tile(points, colors, cell)
	var indices := PackedInt32Array()
	for quad: int in points.size() / 4:
		var first := quad * 4
		indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)


func _add_tile(points: PackedVector2Array, colors: PackedColorArray, cell: Vector2i) -> void:
	var base := to_screen(Vector2(cell) * TILE)
	var left := base + Vector2(-TILE, TILE * 0.5)
	var right := base + Vector2(TILE, TILE * 0.5)
	var bottom := base + Vector2(0, TILE)
	# 每格顏色略有差異，看起來像舊柏油，不像棋盤。
	var shade := float(posmod(cell.x * 73 + cell.y * 151 + cell.x * cell.y * 7, 10)) / 9.0
	var top_color := _theme.ground.lerp(_theme.ground_alt, shade)
	if _planks.has(cell):
		top_color = _theme.low.darkened(0.08 * float((cell.x + cell.y) % 2))
	points.append_array([base, right, bottom, left])
	colors.append_array([top_color, top_color, top_color, top_color])
	# 地面斷掉的地方往下漸漸變黑，像漂在空中。
	var down := Vector2(0, _theme.edge_depth)
	if type_at(cell + Vector2i(0, 1)) == DreamLayout.VOID:
		var fade := Color(_theme.edge_left, 0.0)
		points.append_array([left, bottom, bottom + down, left + down])
		colors.append_array([_theme.edge_left, _theme.edge_left, fade, fade])
	if type_at(cell + Vector2i(1, 0)) == DreamLayout.VOID:
		var fade := Color(_theme.edge_right, 0.0)
		points.append_array([bottom, right, right + down, bottom + down])
		colors.append_array([_theme.edge_right, _theme.edge_right, fade, fade])
