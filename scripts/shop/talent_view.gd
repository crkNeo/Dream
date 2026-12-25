class_name TalentView
extends ShopView
## 帳本：天賦樹。從中間往外走，選遠的節點會把路上的一起點。中間是洗點。

const CENTER := Vector2(412, 158)
const NAMES: Array[String] = ["恐懼", "慾望", "重複", "預知", "清醒"]
const TINTS: Array[Color] = [
	Color(0.68, 0.52, 1.0), Color(1.0, 0.58, 0.72), Color(1.0, 0.80, 0.42),
	Color(0.42, 0.90, 0.80), Color(0.55, 0.74, 1.0),
]
## 小點、中點、核心畫多大。
const SIZES: Array[float] = [4.6, 7.5, 10.0]
const NONE := -2
const WASH := -1

## 選到第幾個節點。一開始哪個都不選，連按才不會不小心花掉。
var index := NONE
var is_sure := false

var _nodes: Array[TalentData] = Talents.TREE.nodes
## 走到選到的節點，路上要點的。
var _path: Array[StringName] = []


func _init() -> void:
	super()
	is_grid = true


func ask() -> void:
	index = NONE
	is_sure = false
	_path.clear()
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
		var under := _at(motion.position)
		if under != NONE:
			_select(under)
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
	_select(_next(way))


func _confirm() -> void:
	if index != WASH:
		Story.talents.take(_nodes[index].id)
		_path = Story.talents.path_to(_nodes[index].id)
	elif _wash_refusal() == "":
		if is_sure:
			Story.talents.wash()
		is_sure = not is_sure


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
	return CENTER if option < 0 else CENTER + _nodes[option].at


func _at(point: Vector2) -> int:
	var best := NONE
	var best_gap := 12.0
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
	var fade := minf(clock * 2.6, 1.0)
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.055, 0.95 * fade))
	_draw_totals(fade)
	for node: TalentData in _nodes:
		for link: StringName in node.links:
			_draw_link(node, Talents.TREE.find(link), fade)
	draw_circle(CENTER, 14.0, Color(0.13, 0.09, 0.15, fade))
	draw_arc(CENTER, 14.0, 0.0, TAU, 32, Color(CREAM, 0.5 * fade), 1.0, true)
	write_center(Rect2(CENTER + Vector2(-20, 4), Vector2(40, 12)), "洗點", 9, Color(CREAM, fade))
	for node: TalentData in _nodes:
		_draw_node(node, fade)
	if index != NONE:
		var size := 14.0 if index == WASH else SIZES[_nodes[index].kind]
		draw_arc(_spot(index), size + 4.0, 0.0, TAU, 32, Color(GOLD, fade), 1.6, true)
	_draw_words(fade)


## 左邊：點數，和現在加起來有多少。
func _draw_totals(fade: float) -> void:
	write(Vector2(20, 34), "帳本", 20, Color(CREAM, fade), serif())
	var points := "天賦點　%d" % Story.talent_points
	write(Vector2(20, 56), points, 13, Color(GOLD if Story.talent_points > 0 else CREAM, fade))
	var most := "點了 %d 個，最多 %d 個" % [Story.talents.taken.size(), Talents.TREE.cap]
	write(Vector2(20, 72), most, 9, Color(DIM, 0.6 * fade))
	var at := Vector2(20, 92)
	# 核心改變規則，排最前面。
	for node: TalentData in _nodes:
		if node.kind == TalentData.Kind.KEYSTONE and node.id in Story.talents.taken:
			write(at, "核心　" + node.title, 10, Color(TINTS[node.element], fade))
			at.y += 14.0
	var totals := Story.talents.totals()
	var count := 0
	for stat: StringName in TalentData.SHORT:
		if totals.has(stat):
			var spot := at + Vector2(count % 2 * 84.0, floorf(count / 2.0) * 13.0)
			write(spot, TalentData.short_word(stat, totals[stat]), 9, Color(CREAM, 0.8 * fade))
			count += 1


func _draw_link(node: TalentData, other: TalentData, fade: float) -> void:
	var taken := Story.talents.taken
	var from := CENTER if other == null else CENTER + other.at
	var is_lit := node.id in taken and (other == null or other.id in taken)
	# 路的另一頭是中間、點過的，或也在路上。
	var is_next := node.id in _path and (other == null or other.id in _path or other.id in taken)
	is_next = is_next or (other != null and other.id in _path and node.id in taken)
	var tint := Color(TINTS[node.element], (0.95 if is_lit else 0.28) * fade)
	if is_next:
		tint = Color(GOLD, 0.8 * fade)
	draw_line(from, CENTER + node.at, tint, 2.0 if is_lit or is_next else 1.0, true)


func _draw_node(node: TalentData, fade: float) -> void:
	var at := CENTER + node.at
	var tint := TINTS[node.element]
	var is_taken := node.id in Story.talents.taken
	var size := SIZES[node.kind]
	var is_key := node.kind == TalentData.Kind.KEYSTONE
	# 核心是菱形，其他是圓的。
	var corners := 4 if is_key else 20
	var points := PackedVector2Array()
	for corner: int in corners:
		points.append(at + Vector2.from_angle(TAU * corner / corners) * size)
	draw_colored_polygon(points, Color(tint if is_taken else Color(0.10, 0.07, 0.13), fade))
	points.append(points[0])
	var is_next := node.id in _path
	var edge := GOLD if is_next else tint
	var light := 1.0 if is_taken or is_next else 0.6
	draw_polyline(points, Color(edge, light * fade), 1.2, true)
	if node.kind != TalentData.Kind.SMALL and not is_taken:
		draw_circle(at, size * 0.35, Color(tint, 0.6 * fade))
	if is_key:
		var side := -30.0 if node.at.x < -1.0 else 30.0
		var line := Rect2(at + Vector2(side - 20.0, 4), Vector2(40, 12))
		write_center(line, NAMES[node.element], 11, Color(tint, fade))


## 下面說明選到的節點，只寫會發生什麼。
func _draw_words(fade: float) -> void:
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
	var line := Rect2(0, 304, 640, 20)
	write_center(line, title, 14, Color(CREAM, fade), serif())
	line.position.y = 322.0
	write_center(line, words, 11, Color(CREAM, 0.9 * fade))
	line.position.y = 346.0
	var hint := "%s　選擇　　%s　離開" % ["左搖桿" if InputSetup.using_pad else "WASD", cancel_name()]
	write_center(line, hint if act == "" else "%s　　%s" % [act, hint], 11, Color(GOLD, fade))
