class_name TalentView
extends ShopView
## 帳本：天賦樹。從中間往外走，選遠的節點會把路上的一起點。中間是洗點。
## 樹比畫面大，鏡頭跟著選到的節點或滑鼠走。

const CENTER := Vector2(416, 148)
const ZOOM := 1.72
## 圖集一排 8 格，順序和 tools/make_talent_icons.py 的 NAMES 一樣。
const CELL := 192.0
## 中間那盞燈：圖集每格多大，畫多大。
const HEART_CELL := 384.0
const HEART := 84.0
const CELLS: Array[StringName] = [
	&"brave", &"vision", &"calm", &"damage", &"melee", &"spell", &"ranged", &"crit_rate",
	&"crit_damage", &"speed", &"cooldown", &"repeat", &"sleep", &"tough", &"move", &"fear",
	&"fear_damage", &"desire", &"desire_time", &"vicious", &"endless", &"foretold", &"lucid",
	&"beloved", &"seat_0", &"seat_1", &"seat_2", &"fill_0", &"fill_1", &"fill_2", &"gem", &"glow",
]
const NAMES: Array[String] = ["恐懼", "慾望", "重複", "預知", "清醒"]
const TINTS: Array[Color] = [
	Color(0.68, 0.52, 1.0), Color(1.0, 0.58, 0.72), Color(1.0, 0.80, 0.42),
	Color(0.42, 0.90, 0.80), Color(0.55, 0.74, 1.0),
]
## 小點、中點、核心的銅座畫多大，和看起來的半徑。
const SEATS: Array[float] = [27.0, 40.0, 62.0]
const SIZES: Array[float] = [11.5, 18.0, 31.0]
const NIGHT := Color(0.062, 0.04, 0.095)
## 帳本攤開多大。書外面的留白也算在圖裡，所以比畫面大。
const BOOK := Rect2(-21, -17, 683, 333)
## 五個核心的徽章，一格多大。
const BADGE := 256.0
## 選到的節點離中間多遠，鏡頭才開始跟；滑鼠推到邊時最多移多少。
const CALM := Vector2(110, 62)
const REACH := Vector2(150, 118)
const NONE := -2
const WASH := -1

## 選到第幾個節點。一開始哪個都不選，連按才不會不小心花掉。
var index := NONE
var is_sure := false

var _nodes: Array[TalentData] = Talents.TREE.nodes
## 走到選到的節點，路上要點的。
var _path: Array[StringName] = []
## 再點一下就拿得到的。
var _near: Array[StringName] = []
var _look := Vector2.ZERO
var _look_to := Vector2.ZERO
## 最後是用滑鼠選的，鏡頭滑動時要跟著重選。沒有就是 INF。
var _pointer := Vector2.INF
## 樹畫在後面一層，要平滑；票根和按鍵是像素圖，要利。
var _tree := Control.new()


func _init() -> void:
	super()
	is_grid = true
	_tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tree.show_behind_parent = true
	_tree.draw.connect(_draw_tree)
	draw.connect(_tree.queue_redraw)
	add_child(_tree)


func _process(delta: float) -> void:
	super(delta)
	if not visible or _look.distance_to(_look_to) < 0.2:
		return
	_look = _look_to if is_instant else _look.lerp(_look_to, 1.0 - exp(-9.0 * delta))
	if _pointer != Vector2.INF:
		_hover()


func ask() -> void:
	index = NONE
	is_sure = false
	_path.clear()
	_look = Vector2.ZERO
	_look_to = Vector2.ZERO
	_pointer = Vector2.INF
	_find_near()
	open()
	await closed


func handle(event: InputEvent) -> bool:
	if clock < 0.35:
		return true
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	var way := ShopView.way_of(event)
	if way != Vector2.ZERO:
		steer(way)
	elif motion != null:
		_pointer = motion.position
		var pushed := (_pointer - CENTER) / Vector2(212, 142)
		_look_to = pushed.clamp(-Vector2.ONE, Vector2.ONE) * REACH
		_look = _look_to if is_instant else _look
		_hover()
	elif ShopView.is_cancel(event):
		if is_sure:
			is_sure = false
		else:
			close(0)
	elif ShopView.is_confirm(event) and index != NONE:
		if mouse == null or (not mouse.double_click and _at(mouse.position) == index):
			_confirm()
	return true


func steer(way: Vector2) -> void:
	_pointer = Vector2.INF
	_select(_next(way))
	var at := _spot(index) + _look - CENTER
	_look_to += at - _look_to - (at - _look_to).clamp(-CALM, CALM)


func _hover() -> void:
	var under := _at(_pointer)
	if under != NONE:
		_select(under)


func _find_near() -> void:
	_near.clear()
	for node: TalentData in _nodes:
		if Story.talents.path_to(node.id).size() == 1:
			_near.append(node.id)


func _confirm() -> void:
	if index != WASH:
		Story.talents.take(_nodes[index].id)
		Sounds.play(&"ui_learn")
		_path = Story.talents.path_to(_nodes[index].id)
	elif _wash_refusal() == "":
		if is_sure:
			Story.talents.wash()
			Sounds.play(&"ui_buy")
		is_sure = not is_sure
	_find_near()


func _wash_refusal() -> String:
	if Story.talents.taken.is_empty():
		return "還沒有點過天賦"
	var lack := Talents.TREE.wash_cost - Story.money
	return "還差 %d 元" % lack if lack > 0 else ""


func _select(next: int) -> void:
	if next == index:
		return
	index = next
	is_sure = false
	_path.clear()
	if index >= 0:
		_path = Story.talents.path_to(_nodes[index].id)


func _spot(option: int) -> Vector2:
	return _put(Vector2.ZERO if option < 0 else _nodes[option].at)


## 樹上的位置在畫面的哪裡。
func _put(at: Vector2) -> Vector2:
	return CENTER + at * ZOOM - _look


func _at(point: Vector2) -> int:
	var best := NONE
	var best_gap := 24.0
	for option: int in range(WASH, _nodes.size()):
		var gap := _spot(option).distance_to(point)
		if gap < best_gap:
			best = option
			best_gap = gap
	return best


## 往推的方向找最近的節點。
func _next(way: Vector2) -> int:
	var from := _spot(index)
	var best := index
	var best_rank := INF
	for option: int in range(WASH, _nodes.size()):
		var offset := _spot(option) - from
		var facing := offset.normalized().dot(way)
		if facing < 0.5:
			continue
		var rank := offset.length() * (2.2 - facing)
		if rank < best_rank:
			best = option
			best_rank = rank
	return best


func _draw() -> void:
	_draw_totals()
	_draw_words()


## 攤開的帳本：先畫紙，中間是樹，最後蓋上挖空右頁的那一張，樹就只在右頁裡。
func _draw_tree() -> void:
	_tree.draw_rect(Rect2(0, 0, 640, 360), NIGHT)
	_tree.draw_texture_rect(ShopView.smooth("res://art/ui/ledger_page.png"), BOOK, false)
	# 每個方向後面有一片自己的顏色，不看字也知道走到哪裡。
	for node: TalentData in _nodes:
		if node.kind == TalentData.Kind.KEYSTONE:
			_cell(&"glow", _put(node.at * 0.72), 330.0, Color(TINTS[node.element], 0.17))
	for ring: int in 3:
		var points := PackedVector2Array()
		for corner: int in 73:
			var round_at := Vector2.from_angle(TAU * corner / 72.0) * Vector2(1.3, 1)
			points.append(_put(round_at * [28.0, 86.0, 137.0][ring]))
		_tree.draw_polyline(points, Color(HudArt.BRASS, 0.13), 1.0, true)
	for node: TalentData in _nodes:
		for link: StringName in node.links:
			_draw_link(node, Talents.TREE.find(link))
	_draw_heart(_put(Vector2.ZERO))
	for node: TalentData in _nodes:
		_draw_node(node)
	var name_at := _put(Vector2.ZERO) + Vector2(-20, 47)
	_label(name_at, 40.0, "洗點", 10, HudArt.LIGHT)
	if index != NONE:
		var size := 29.0 if index == WASH else SIZES[_nodes[index].kind]
		size += 4.0 + sin(clock * 5.0) * 0.8
		_tree.draw_arc(_spot(index), size, 0.0, TAU, 48, HudArt.INK, 4.0, true)
		_tree.draw_arc(_spot(index), size, 0.0, TAU, 48, HudArt.LIGHT, 1.8, true)
	# 書外面沒有樹。
	_tree.draw_rect(Rect2(0, 292, 640, 68), NIGHT)
	_tree.draw_rect(Rect2(0, 0, 640, 5), NIGHT)
	_tree.draw_rect(Rect2(0, 0, 8, 360), NIGHT)
	_tree.draw_rect(Rect2(632, 0, 8, 360), NIGHT)
	_tree.draw_texture_rect(ShopView.smooth("res://art/ui/ledger_front.png"), BOOK, false)


## 正中間的燈：銅輪慢慢轉，火一直燒。五顆寶石對著五個方向，點過那個方向就亮。
func _draw_heart(at: Vector2) -> void:
	var flicker := sin(clock * 7.3) * 0.03 + sin(clock * 11.9) * 0.02
	_cell(&"glow", at, 190.0, Color(1.0, 0.56, 0.24, 0.5 + flicker))
	_tree.draw_set_transform(at, clock * 0.08)
	_heart_part(0, Vector2.ZERO)
	_tree.draw_set_transform(Vector2.ZERO)
	_heart_part(1, at)
	_heart_part(3 + int(clock * 11.0) % 8, at)
	_heart_part(2, at)
	for node: TalentData in _nodes:
		if node.kind != TalentData.Kind.KEYSTONE:
			continue
		var spot := at + (node.at / Vector2(1.3, 1)).normalized() * 25.5
		var is_lit := Story.talents.taken.any(
			func(id: StringName) -> bool: return Talents.TREE.find(id).element == node.element
		)
		var tint := TINTS[node.element]
		if is_lit:
			_cell(&"glow", spot, 26.0, Color(tint, 0.85))
		_cell(&"gem", spot, 11.0, tint if is_lit else tint.darkened(0.62))


func _heart_part(part: int, at: Vector2) -> void:
	var from := Vector2(part % 6, floorf(part / 6.0)) * HEART_CELL
	var box := Rect2(at - Vector2.ONE * HEART * 0.5, Vector2.ONE * HEART)
	var sheet := ShopView.smooth("res://art/ui/talent_heart.png")
	_tree.draw_texture_rect_region(sheet, box, Rect2(from, Vector2.ONE * HEART_CELL))


func _cell(title: StringName, at: Vector2, size: float, tint := Color.WHITE) -> void:
	var place := CELLS.find(title)
	var from := Vector2(place % 8, floorf(place / 8.0)) * CELL
	var box := Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	var sheet := ShopView.smooth("res://art/ui/talents.png")
	_tree.draw_texture_rect_region(sheet, box, Rect2(from, Vector2.ONE * CELL), tint)


func _label(at: Vector2, wide: float, text: String, size: int, tint: Color) -> void:
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	_tree.draw_string_outline(serif(), at, text, middle, wide, size, 5, HudArt.INK)
	_tree.draw_string(serif(), at, text, middle, wide, size, tint)


## 左邊：點數，和現在加起來有多少。
func _draw_totals() -> void:
	write(Vector2(44, 46), "帳本", 18, HudArt.GOLD, serif())
	var points := str(Story.talent_points)
	var left := 190.0 - HudArt.width_of(points, 15)
	write(Vector2(left, 45), points, 15, HudArt.LIGHT)
	HudArt.put(self, &"talent", Vector2(left - 17.0, 33))
	var most := "點了 %d 個，最多 %d 個" % [Story.talents.taken.size(), Talents.TREE.cap]
	write(Vector2(44, 63), most, 10, HudArt.DIM)
	draw_rect(Rect2(44, 69, 146, 1), Color(HudArt.BRASS, 0.5))
	var at := Vector2(44, 85)
	# 核心改變規則，排最前面。
	for node: TalentData in _nodes:
		if node.kind == TalentData.Kind.KEYSTONE and node.id in Story.talents.taken:
			write(at, "核心　" + node.title, 11, TINTS[node.element])
			at.y += 15.0
	var totals := Story.talents.totals()
	var count := 0
	for stat: StringName in TalentData.SHORT:
		if totals.has(stat):
			var spot := at + Vector2(count % 2 * 76.0, floorf(count / 2.0) * 14.0)
			write(spot, TalentData.short_word(stat, totals[stat]), 9, HudArt.TEXT)
			count += 1


## 沒走的路是暗的銅線，走過的亮成那個方向的顏色，準備要走的是金色。
func _draw_link(node: TalentData, other: TalentData) -> void:
	var taken := Story.talents.taken
	var from := _put(Vector2.ZERO if other == null else other.at)
	var to := _put(node.at)
	var is_lit := node.id in taken and (other == null or other.id in taken)
	# 路的另一頭是中間、點過的，或也在路上。
	var is_next := node.id in _path and (other == null or other.id in _path or other.id in taken)
	is_next = is_next or (other != null and other.id in _path and node.id in taken)
	var tint := TINTS[node.element]
	_tree.draw_line(from, to, HudArt.INK, 5.0, true)
	if is_lit:
		_tree.draw_line(from, to, Color(tint, 0.28), 9.0, true)
		_tree.draw_line(from, to, tint, 3.0, true)
		_tree.draw_line(from, to, tint.lightened(0.7), 1.0, true)
	elif is_next:
		var light := 0.75 + sin(clock * 5.0) * 0.25
		_tree.draw_line(from, to, Color(HudArt.LIGHT, light), 2.6, true)
	else:
		_tree.draw_line(from, to, Color(HudArt.BRASS.darkened(0.45), 0.9), 2.2, true)


func _draw_node(node: TalentData) -> void:
	var at := _put(node.at)
	var tint := TINTS[node.element]
	var size := SEATS[node.kind]
	var is_taken := node.id in Story.talents.taken
	var is_next := node.id in _path
	# 拿得到的亮一點，還遠的沉在暗處。
	var light := 0.95 if is_taken or is_next else (0.8 if node.id in _near else 0.5)
	if is_taken:
		_cell(&"glow", at, size * 2.1, Color(tint, 0.75 + sin(clock * 2.0 + at.x) * 0.07))
	elif is_next:
		_cell(&"glow", at, size * 1.9, Color(HudArt.LIGHT, 0.5 + sin(clock * 5.0) * 0.15))
	if node.kind == TalentData.Kind.KEYSTONE:
		_draw_badge(node, at, light)
		return
	var enamel := tint.darkened(0.25) if is_taken else tint.darkened(0.8)
	_cell(StringName("fill_%d" % node.kind), at, size, enamel)
	# 圖示看第一個數值：中點和核心最主要的效果寫在最前面。
	var ink := Color(1.0, 0.97, 0.88) if is_taken else tint.lerp(HudArt.TEXT, 0.35)
	var share: float = [0.62, 0.62, 0.56][node.kind]
	_cell(node.stats.keys()[0], at, size * share, Color(ink * light, 1.0))
	_cell(StringName("seat_%d" % node.kind), at, size, Color(light, light, light))


## 核心是一枚徽章，還拿不到的時候沉在暗處。
func _draw_badge(node: TalentData, at: Vector2, light: float) -> void:
	var size := SEATS[node.kind]
	var box := Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	var from := Rect2(node.element * BADGE, 0, BADGE, BADGE)
	var shade_of := Color(light, light, light * 1.05)
	var sheet := ShopView.smooth("res://art/ui/badges.png")
	_tree.draw_texture_rect_region(sheet, box, from, shade_of)
	# 名字寫在離中間遠的那一側，不壓到走過來的節點。
	var gap := size * 0.5 + 13.0 if node.at.y > 0.0 else -size * 0.5 - 9.0
	_label(at + Vector2(-40, gap), 80.0, NAMES[node.element], 13, TINTS[node.element])


## 下面說明選到的節點，只寫會發生什麼。
func _draw_words() -> void:
	var title := "選一個節點看說明"
	var words := "從中間往外走。選遠的節點，路上的會一起點。"
	var act := ""
	if index == WASH:
		title = "洗點"
		words = "點數全部退回來，可以重新點。　%d 元" % Talents.TREE.wash_cost
		act = _wash_refusal() if _wash_refusal() != "" else "%s　洗掉" % confirm_name()
		if is_sure:
			act = "真的要全部洗掉嗎？　再按一次 %s" % confirm_name()
	elif index != NONE:
		var node := _nodes[index]
		var kinds: Array[String] = ["%s・小點", "%s・中點", "%s・核心"]
		title = kinds[node.kind] % NAMES[node.element]
		if node.title != "":
			title = "%s　%s" % [node.title, title]
		words = node.summary()
		act = "%s　點下去，用 %d 點" % [confirm_name(), _path.size()]
		if _path.is_empty():
			act = "已經點了"
		elif _path.size() > Story.talent_points:
			act = "走到這裡要 %d 點" % _path.size()
	write_center(Rect2(0, 312, 640, 20), title, 14, HudArt.GOLD, serif())
	var hint := "%s　選擇　　%s　離開" % ["左搖桿" if InputSetup.using_pad else "WASD", cancel_name()]
	if act != "":
		hint = "%s　　%s" % [act, hint]
	_foot(words, hint, HudArt.GOLD if is_sure else HudArt.TEXT)
