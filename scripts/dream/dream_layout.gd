class_name DreamLayout
extends RefCounted
## 用 Edgar 把地塊拼成一張夢，再把接縫和邊緣打散。可以分成很多小步，載入時不卡畫面。

const VOID := 0
const FLOOR := 1
const BUILDING := 2
const TREE := 3
const LAMP := 4
const LOW := 5
const MARGIN := 3
const MAX_ATTEMPTS := 8
const LOOP_ATTEMPTS := 4
const ITERATION_LIMIT := 1500
const MIN_EXIT_DISTANCE := 28
const SIDES: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)
]
## 繞一圈的 8 個鄰格，用來判斷拿掉一格會不會把路切斷。
const RING: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)
]
## 地面材質編號，和 dream_ground.gdshader 一致。
const SURFACES := {"road": 1, "lot": 2, "grass": 3, "brick": 4, "sand": 5, "walk": 6, "stone": 7}
const WALK := 6
const STONE := 7
const CAR: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const TILE_TYPES := {"_": VOID, "#": BUILDING, "t": TREE, "l": LAMP, "c": LOW, "r": LOW, "b": LOW}

var size := Vector2i.ZERO
var cells := PackedByteArray()
var start_cell := Vector2i.ZERO
var exit_cell := Vector2i.ZERO
## 最深處那樣東西的位置，沒有的話是 (-1, -1)。
var relic_cell := Vector2i(-1, -1)
var guard_cell := Vector2i.ZERO
## 主路上的長椅。
var benches: Array[Vector2i] = []
var pack_cells: Array[Vector2i] = []
var shard_cells: Array[Vector2i] = []
var planks: Dictionary[Vector2i, bool] = {}
var surfaces := PackedByteArray()
var markings := PackedByteArray()
var fenced := PackedByteArray()
## 每一種用途的區，中間在哪一格。
var centers: Dictionary[StringName, Vector2i] = {}
var houses: Array[Rect2i] = []
## x、y 是左上角的格子，z 是 0 沿 x 停、1 沿 y 停。
var cars: Array[Vector3i] = []
## 單格矮障礙所在地塊的標線種類，用來決定放什麼。
var single_places: Dictionary[Vector2i, String] = {}
var area_count := 0
## 用了第幾種地形，0 是原本那種。
var form := 0
var attempts := 0
var error := ""

var _theme: DreamTheme
var _seed := 0
var _areas := PackedStringArray()
var _links := PackedStringArray()
var _generator: GraphBasedGeneratorGrid2D
var _chunk_of: Dictionary[RoomTemplateGrid2D, DreamChunk] = {}
var _owner := PackedInt32Array()
var _locked: Dictionary[Vector2i, bool] = {}
var _linked: Dictionary[Vector2i, bool] = {}


func begin(theme: DreamTheme, map_seed: int) -> void:
	_theme = theme
	_seed = map_seed
	if not theme.seeds.is_empty():
		_seed = theme.seeds[posmod(map_seed, theme.seeds.size())]
	attempts = 0
	error = ""
	_next_attempt()


## 種子決定是哪一種地形，所以同一個種子永遠是同一張圖。
func _pick_form() -> void:
	_areas = _theme.areas.duplicate()
	_links = _theme.links.duplicate()
	form = posmod(_seed, _theme.forms.size() + 1)
	if form == 0:
		return
	_links = PackedStringArray()
	var own := PackedStringArray()
	for entry: String in _theme.forms[form - 1]:
		if entry.contains(":"):
			own.append(entry)
		else:
			_links.append(entry)
	if not own.is_empty():
		_areas = own


## 骨架再打散：岔路改接到同一種區的別處，路中間有時多一段。拼不起來時就不打散。
func _shuffle_form() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, attempts])
	var roles: Dictionary[String, String] = {}
	for entry: String in _areas:
		roles[entry.get_slice(":", 0)] = entry.get_slice(":", 1)
	var longer: Array[int] = []
	for index: int in _links.size():
		var mark := "~" if _links[index].contains("~") else "-"
		var from := _links[index].get_slice(mark, 0)
		var to := _links[index].get_slice(mark, 1)
		if roles[to] == "branch":
			var spots: Array[String] = []
			for area: String in roles:
				if roles[area] == roles[from]:
					spots.append(area)
			_links[index] = spots[rng.randi() % spots.size()] + mark + to
		elif roles[from] == "path" or roles[to] == "path":
			longer.append(index)
	if longer.is_empty() or rng.randf() < 0.4:
		return
	var at := longer[rng.randi() % longer.size()]
	var joint := "~" if _links[at].contains("~") else "-"
	_areas.append("more:path")
	_links.append("more" + joint + _links[at].get_slice(joint, 1))
	_links[at] = _links[at].get_slice(joint, 0) + joint + "more"


## 只有一塊地的固定場地，王的房間用這個。
func build_arena(theme: DreamTheme, chunk: DreamChunk, map_seed: int) -> void:
	_theme = theme
	_seed = map_seed
	attempts = 1
	error = ""
	# 一半的時候左右翻過來，同一隻王的場地也不會每次一樣。
	var is_flipped := map_seed % 2 == 0
	var wide := chunk.size()
	size = (Vector2i(wide.y, wide.x) if is_flipped else wide) + Vector2i.ONE * MARGIN * 2
	_clear_grids()
	_stamp_chunk(chunk, Vector2i.ONE * MARGIN, is_flipped, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = map_seed
	_roughen(rng)
	_smooth()
	area_count = 1
	_dress()


## 每次最多算 budget_ms 毫秒，回傳是否結束。結束後看 error 是否為空。
func step(budget_ms: int) -> bool:
	if _generator == null:
		return true
	var report := _generator.step(1000000, budget_ms)
	if not report["done"]:
		return false
	var layout := report["layout"] as LayoutGrid2D
	if layout != null and _assemble(layout):
		error = ""
		_generator = null
		return true
	error = _generator.error if layout == null else "地圖不合格"
	_generator = null
	if attempts >= MAX_ATTEMPTS:
		return true
	_next_attempt()
	return false


func finish() -> bool:
	while not step(0):
		pass
	return error == ""


func index_of(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func type_at(cell: Vector2i) -> int:
	return cells[index_of(cell)] if is_inside(cell) else VOID


func _next_attempt() -> void:
	attempts += 1
	_pick_form()
	if attempts <= LOOP_ATTEMPTS:
		_shuffle_form()
	var level := LevelDescriptionGrid2D.new()
	level.room_template_repeat_mode_default = RoomTemplateRepeatMode.NO_IMMEDIATE
	level.minimum_room_distance = _theme.spacing
	_chunk_of.clear()
	var descriptions: Dictionary[String, RoomDescriptionGrid2D] = {}
	for entry: String in _areas:
		var parts := entry.split(":")
		if not descriptions.has(parts[1]):
			descriptions[parts[1]] = _describe(parts[1])
		level.add_room(parts[0], descriptions[parts[1]])
	for entry: String in _links_for_attempt():
		if not entry.contains("~"):
			var ends := entry.split("-")
			level.add_connection(ends[0], ends[1])
			continue
		if not descriptions.has("bridge"):
			descriptions["bridge"] = _describe("bridge")
		var sides := entry.split("~")
		level.add_room(entry, descriptions["bridge"])
		level.add_connection(sides[0], entry)
		level.add_connection(entry, sides[1])
	var settings := GraphBasedGeneratorConfiguration.new()
	settings.early_stop_if_iterations_exceeded = ITERATION_LIMIT
	_generator = GraphBasedGeneratorGrid2D.new(level, settings)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + (attempts - 1) * 7919
	_generator.inject_random_generator(rng)
	_generator.begin_generation()


## 前幾次照設定連接；一直排不出來時，拿掉會繞成圈的連接，保證做得出地圖。
func _links_for_attempt() -> PackedStringArray:
	if attempts <= LOOP_ATTEMPTS:
		return _links
	var group: Dictionary[String, int] = {}
	for index: int in _areas.size():
		group[_areas[index].split(":")[0]] = index
	var kept := PackedStringArray()
	for entry: String in _links:
		var ends := entry.split("~") if entry.contains("~") else entry.split("-")
		var from := group[ends[0]]
		var to := group[ends[1]]
		if from == to:
			continue
		kept.append(entry)
		for area: String in group.keys():
			if group[area] == to:
				group[area] = from
	return kept


func _describe(role: String) -> RoomDescriptionGrid2D:
	var templates: Array[RoomTemplateGrid2D] = []
	# 沿對角線翻面，在斜俯視畫面上剛好是左右翻轉，圖可以直接共用。
	var turns: Array[int] = [
		TransformationGrid2D.IDENTITY, TransformationGrid2D.DIAGONAL_13
	]
	for chunk: DreamChunk in _theme.chunks_for(role):
		var area := chunk.size()
		var template := RoomTemplateGrid2D.new(
			PolygonGrid2D.get_rectangle(area.x, area.y),
			ManualDoorModeGrid2D.new(chunk.openings()),
			chunk.title,
			RoomTemplateRepeatMode.INHERIT,
			turns
		)
		_chunk_of[template] = chunk
		templates.append(template)
	return RoomDescriptionGrid2D.new(role == "bridge", templates)


func _assemble(layout: LayoutGrid2D) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 1
	_measure(layout)
	for index: int in layout.rooms.size():
		_stamp(layout.rooms[index], index)
	_seal_unlinked(layout)
	_roughen(rng)
	_smooth()
	area_count = _areas.size()
	if _has_leak() or not _clean_up():
		return false
	_dress()
	return true


func _measure(layout: LayoutGrid2D) -> void:
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	for room: LayoutRoomGrid2D in layout.rooms:
		for point: Vector2i in room.outline.get_points():
			low = low.min(room.position + point)
			high = high.max(room.position + point)
	size = high - low + Vector2i.ONE * MARGIN * 2
	for room: LayoutRoomGrid2D in layout.rooms:
		room.position += Vector2i.ONE * MARGIN - low
	_clear_grids()


func _clear_grids() -> void:
	cells = PackedByteArray()
	cells.resize(size.x * size.y)
	_owner = PackedInt32Array()
	_owner.resize(size.x * size.y)
	_owner.fill(-1)
	_locked.clear()
	_linked.clear()
	planks.clear()
	houses.clear()
	cars.clear()
	single_places.clear()
	relic_cell = Vector2i(-1, -1)
	surfaces = PackedByteArray()
	surfaces.resize(cells.size())
	markings = PackedByteArray()
	markings.resize(cells.size())
	fenced = PackedByteArray()
	fenced.resize(cells.size())
	pack_cells.clear()
	benches.clear()
	shard_cells.clear()
	centers.clear()


func _stamp(room: LayoutRoomGrid2D, index: int) -> void:
	var is_flipped := room.transformation == TransformationGrid2D.DIAGONAL_13
	_stamp_chunk(_chunk_of[room.room_template], room.position, is_flipped, index)


func _stamp_chunk(chunk: DreamChunk, corner: Vector2i, is_flipped: bool, index: int) -> void:
	var lines := chunk.rows()
	var wide := chunk.size()
	centers[StringName(chunk.role)] = corner + (Vector2i(wide.y, wide.x) if is_flipped else wide) / 2
	for y: int in lines.size():
		for x: int in lines[y].length():
			var cell := corner + (Vector2i(y, x) if is_flipped else Vector2i(x, y))
			var symbol := lines[y][x]
			var type: int = TILE_TYPES.get(symbol, FLOOR)
			cells[index_of(cell)] = type
			_owner[index_of(cell)] = index
			surfaces[index_of(cell)] = STONE if symbol == "," else int(SURFACES[chunk.surface])
			fenced[index_of(cell)] = 1 if chunk.fenced else 0
			markings[index_of(cell)] = _marking(chunk, Vector2i(x, y), is_flipped)
			if symbol == "c":
				single_places[cell] = chunk.marking
			elif symbol == "b":
				single_places[cell] = "bench"
				if chunk.role == "path":
					benches.append(cell)
			elif symbol == "r":
				relic_cell = cell
			if type != FLOOR:
				continue
			match symbol:
				"S":
					start_cell = cell
				"X":
					exit_cell = cell
				"G":
					guard_cell = cell
				"e":
					pack_cells.append(cell)
				"s":
					shard_cells.append(cell)
				"=":
					planks[cell] = true
			if symbol != "." and symbol != ",":
				_lock_around(cell)
	_find_shapes(corner, lines, is_flipped)


## 標線編號：1、2 中線，3、4 斑馬線，5、6 停車格。單數沿 x，雙數沿 y。
func _marking(chunk: DreamChunk, at: Vector2i, is_flipped: bool) -> int:
	var area := chunk.size()
	var code := 0
	match chunk.marking:
		"lane":
			if area.x >= area.y and at.y == area.y / 2 - 1:
				code = 1
			elif area.x < area.y and at.x == area.x / 2 - 1:
				code = 2
		"crosswalk":
			if at.y == 2 and at.x >= 4 and at.x <= area.x - 5:
				code = 3
			elif at.x == area.x - 3 and at.y >= 4 and at.y <= area.y - 5:
				code = 4
		"parking":
			var is_row := at.y == 2 or at.y == 3 or at.y == 7 or at.y == 8
			if is_row and at.x % 2 == 1 and at.x >= 3 and at.x <= 13:
				code = 5
	if code == 0 or not is_flipped:
		return code
	return code + 1 if code % 2 == 1 else code - 1


## 把相鄰的 # 合成一棟房子，2×2 的 c 合成一輛車。
func _find_shapes(origin: Vector2i, lines: PackedStringArray, is_flipped: bool) -> void:
	var used: Dictionary[Vector2i, bool] = {}
	for y: int in lines.size():
		for x: int in lines[y].length():
			var at := Vector2i(x, y)
			if used.has(at):
				continue
			if _is_symbol(lines, at, "#"):
				var area := _grow_rect(lines, at, used)
				for step_y: int in area.y:
					for step_x: int in area.x:
						used[at + Vector2i(step_x, step_y)] = true
				if is_flipped:
					houses.append(Rect2i(origin + Vector2i(y, x), Vector2i(area.y, area.x)))
				else:
					houses.append(Rect2i(origin + at, area))
			elif _is_car(lines, at, used):
				for offset: Vector2i in CAR:
					used[at + offset] = true
				var spot := origin + (Vector2i(y, x) if is_flipped else at)
				cars.append(Vector3i(spot.x, spot.y, 0 if is_flipped else 1))


func _is_symbol(lines: PackedStringArray, at: Vector2i, symbol: String) -> bool:
	if at.y < 0 or at.y >= lines.size() or at.x < 0 or at.x >= lines[at.y].length():
		return false
	return lines[at.y][at.x] == symbol


func _is_car(lines: PackedStringArray, at: Vector2i, used: Dictionary[Vector2i, bool]) -> bool:
	for offset: Vector2i in CAR:
		if used.has(at + offset) or not _is_symbol(lines, at + offset, "c"):
			return false
	return true


func _grow_rect(
	lines: PackedStringArray, at: Vector2i, used: Dictionary[Vector2i, bool]
) -> Vector2i:
	var area := Vector2i.ONE
	while _is_free_building(lines, at + Vector2i(area.x, 0), used):
		area.x += 1
	while true:
		for x: int in area.x:
			if not _is_free_building(lines, at + Vector2i(x, area.y), used):
				return area
		area.y += 1
	return area


func _is_free_building(
	lines: PackedStringArray, at: Vector2i, used: Dictionary[Vector2i, bool]
) -> bool:
	return _is_symbol(lines, at, "#") and not used.has(at)


## 補上長出來的地面材質，房子和路邊鋪人行道。
func _dress() -> void:
	var base := surfaces.duplicate()
	for y: int in size.y:
		for x: int in size.x:
			var cell := Vector2i(x, y)
			var index := index_of(cell)
			if type_at(cell) == VOID:
				surfaces[index] = 0
				markings[index] = 0
				continue
			var kind := base[index]
			var by_building := false
			var by_edge := false
			for step: Vector2i in RING:
				var near := type_at(cell + step)
				by_building = by_building or near == BUILDING
				by_edge = by_edge or near == VOID
				if kind == 0 and near != VOID:
					kind = base[index_of(cell + step)]
			if type_at(cell) == BUILDING:
				by_building = true
			if by_building and (kind == 1 or kind == 2 or kind == 4):
				kind = WALK
			elif by_edge and kind == 1:
				kind = WALK
			surfaces[index] = maxi(kind, 1)


func _lock_around(cell: Vector2i) -> void:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			_locked[cell + Vector2i(x, y)] = true


## 沒有設定相連、只是剛好靠在一起的兩區，中間留一道空隙，岔路才真的是岔路。
func _seal_unlinked(layout: LayoutGrid2D) -> void:
	for index: int in layout.rooms.size():
		var room := layout.rooms[index]
		for door: LayoutDoorGrid2D in room.doors:
			for other: int in layout.rooms.size():
				if layout.rooms[other].room == door.to_room:
					_linked[Vector2i(index, other)] = true
			_lock_door(room, door)
	var closing: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			var cell := Vector2i(x, y)
			var mine := _owner[index_of(cell)]
			if mine < 0 or type_at(cell) != FLOOR or _locked.has(cell):
				continue
			for step: Vector2i in SIDES:
				var next := cell + step
				if not is_inside(next):
					continue
				var theirs := _owner[index_of(next)]
				if theirs >= 0 and theirs != mine and not _linked.has(Vector2i(mine, theirs)):
					closing.append(cell)
					break
	for cell: Vector2i in closing:
		cells[index_of(cell)] = VOID


## 開口附近的地面不能被侵蝕掉。
func _lock_door(room: LayoutRoomGrid2D, door: LayoutDoorGrid2D) -> void:
	var from := room.position + door.door_line.from
	var to := room.position + door.door_line.to
	var low := from.min(to)
	var high := from.max(to)
	for y: int in range(low.y - 2, high.y + 2):
		for x: int in range(low.x - 2, high.x + 2):
			_locked[Vector2i(x, y)] = true


## 邊緣隨機長出或缺掉幾格，看不出原本是方塊。
func _roughen(rng: RandomNumberGenerator) -> void:
	for turn: int in 2:
		var growing: Array[Vector2i] = []
		for y: int in range(1, size.y - 1):
			for x: int in range(1, size.x - 1):
				var cell := Vector2i(x, y)
				if type_at(cell) == VOID and _can_grow(cell) and rng.randf() < 0.3:
					growing.append(cell)
		for cell: Vector2i in growing:
			# 前面長出的格子可能讓這格變成捷徑，所以再檢查一次。
			if _can_grow(cell):
				cells[index_of(cell)] = FLOOR
				_owner[index_of(cell)] = _touching_owner(cell)
	for turn: int in 2:
		for y: int in range(1, size.y - 1):
			for x: int in range(1, size.x - 1):
				var cell := Vector2i(x, y)
				if type_at(cell) != FLOOR or _locked.has(cell) or not _touches_void(cell):
					continue
				if rng.randf() < 0.28 and _is_safe_to_remove(cell):
					cells[index_of(cell)] = VOID


## 剪掉只有一格寬的毛刺、補起凹洞，角色才不會被邊緣勾住。
func _smooth() -> void:
	for turn: int in 2:
		for y: int in range(1, size.y - 1):
			for x: int in range(1, size.x - 1):
				var cell := Vector2i(x, y)
				var near := 0
				for side: Vector2i in SIDES:
					if type_at(cell + side) == FLOOR:
						near += 1
				if type_at(cell) == FLOOR and near <= 1 and not _locked.has(cell):
					cells[index_of(cell)] = VOID
				elif type_at(cell) == VOID and near >= 3 and _can_grow(cell):
					cells[index_of(cell)] = FLOOR
					_owner[index_of(cell)] = _touching_owner(cell)


## 沒有相連的兩區若還是走得過去，這張就不用，重新產生。
func _has_leak() -> bool:
	for y: int in range(1, size.y - 1):
		for x: int in range(1, size.x - 1):
			var cell := Vector2i(x, y)
			if type_at(cell) != FLOOR:
				continue
			var mine := _owner[index_of(cell)]
			for side: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if type_at(cell + side) != FLOOR:
					continue
				var theirs := _owner[index_of(cell + side)]
				if theirs != mine and not _linked.has(Vector2i(mine, theirs)):
					return true
	return false


func _touching_owner(cell: Vector2i) -> int:
	for step: Vector2i in SIDES:
		if type_at(cell + step) == FLOOR:
			return _owner[index_of(cell + step)]
	return -1


## 只在單一區的旁邊長，不會把兩區連起來。
func _can_grow(cell: Vector2i) -> bool:
	var near := -1
	var touches := false
	for step: Vector2i in SIDES:
		touches = touches or type_at(cell + step) == FLOOR
	if not touches:
		return false
	for step: Vector2i in RING:
		if type_at(cell + step) == VOID:
			continue
		# 窄板旁邊不長東西，板子才真的窄。
		if planks.has(cell + step):
			return false
		var owner := _owner[index_of(cell + step)]
		if near >= 0 and owner != near:
			return false
		near = owner
	return true


func _touches_void(cell: Vector2i) -> bool:
	for step: Vector2i in SIDES:
		if type_at(cell + step) == VOID:
			return true
	return false


## 周圍的地面若仍然連成一段，拿掉這格就不會切斷路。
func _is_safe_to_remove(cell: Vector2i) -> bool:
	var groups := 0
	for index: int in RING.size():
		var here := type_at(cell + RING[index]) == FLOOR
		var before := type_at(cell + RING[index - 1]) == FLOOR
		if here and not before:
			groups += 1
	return groups == 1


## 走不到的地面拿掉，並確認出口走得到、也不會太近。
func _clean_up() -> bool:
	var steps := PackedInt32Array()
	steps.resize(cells.size())
	steps.fill(-1)
	steps[index_of(start_cell)] = 0
	var queue: Array[Vector2i] = [start_cell]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for step: Vector2i in SIDES:
			var next := cell + step
			if type_at(next) == FLOOR and steps[index_of(next)] < 0:
				steps[index_of(next)] = steps[index_of(cell)] + 1
				queue.append(next)
	for index: int in cells.size():
		if cells[index] == FLOOR and steps[index] < 0:
			cells[index] = VOID
	for cell: Vector2i in _marked_cells():
		if steps[index_of(cell)] < 0:
			return false
	return steps[index_of(exit_cell)] >= MIN_EXIT_DISTANCE


func _marked_cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = [guard_cell, exit_cell]
	found.append_array(pack_cells)
	found.append_array(shard_cells)
	return found
