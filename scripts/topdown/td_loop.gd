class_name TdLoop
extends Node2D
## 夢的規則「終點就是起點」：第一次走進門會回到起點，同一群敵人又站在原地。
## 只有一張長椅不一樣：椅子上的車票沒有剪過。拿到它，門才真的通往外面。

const TOUCH := 46.0
const PAPER := Color(1.0, 0.95, 0.8)
const INK := Color(0.72, 0.3, 0.24)
const SHINE := Color(1.0, 0.86, 0.5)
## 挑哪張長椅：走到門的路上，大約過一半的那張。
const WHERE := 0.55

var room: TdRoom
## 第幾圈，從 1 開始。
var lap := 1
var has_ticket := false
## 不一樣的那張長椅。
var bench := Vector2.ZERO

var _clock := 0.0
var _glow := DreamGlow.new()


static func create(host: TdRoom, benches: Array[Vector2i]) -> TdLoop:
	var loop := TdLoop.new()
	loop.room = host
	loop.bench = _pick(host.map, benches)
	loop.position = TdMap.to_screen(loop.bench).round() + Vector2(0, host.map.drop_at(loop.bench))
	loop._glow.material = DreamScenery.glow_material()
	return loop


## 呼叫前要先算好從起點走到每一格多遠。
static func _pick(map: TdMap, benches: Array[Vector2i]) -> Vector2:
	var whole := map.distance_at(map.exit_cell)
	var best := map.exit_cell
	var best_gap := INF
	for cell: Vector2i in benches:
		for side: Vector2i in DreamLayout.SIDES:
			if map.type_at(cell + side) != DreamLayout.FLOOR:
				continue
			var gap := absf(map.distance_at(cell + side) - whole * WHERE)
			if gap < best_gap:
				best_gap = gap
				best = cell
	return TdMap.cell_center(best)


func _init() -> void:
	visible = false
	# 浮在長椅前面，不能被椅背擋住。
	z_index = 1
	_glow.lift = 34.0
	_glow.reach = 46.0
	_glow.color = SHINE * 0.5
	_glow.show_behind_parent = true
	add_child(_glow)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	_clock += delta
	queue_redraw()
	if not is_waiting() or not room.player.is_alive():
		return
	if room.player.ground.distance_to(bench) <= TOUCH:
		has_ticket = true
		visible = false
		room.found_ticket()


## 第二圈，還沒找到那張票。
func is_waiting() -> bool:
	return lap > 1 and not has_ticket


## 走進門時問：真的可以離開了嗎。第一次不行，回到起點。
func turn_back() -> bool:
	if lap > 1:
		return false
	lap = 2
	visible = true
	return true


func light() -> DreamLamp:
	return DreamLamp.create(bench + Vector2(10, 10), 34.0, 150.0, SHINE, 2.2)


func goal() -> String:
	if has_ticket:
		return "門開了，走進去離開" if room.story == null else "拿到車票了，走進門"
	if lap > 1:
		return "同一條路。找出不一樣的那張長椅"
	return ""


## 沒剪過的車票：四個角都在，慢慢轉。
func _draw() -> void:
	var lift := -36.0 + roundf(sin(_clock * 2.2) * 2.0)
	var wide := maxf(absf(cos(_clock * 1.3)) * 11.0, 2.0)
	draw_rect(Rect2(-wide - 1, lift - 7, wide * 2 + 2, 14), Color(0.16, 0.08, 0.06))
	draw_rect(Rect2(-wide, lift - 6, wide * 2, 12), PAPER)
	if wide > 5.0:
		draw_rect(Rect2(-wide + 2, lift - 3, wide * 1.4, 2), INK)
		draw_rect(Rect2(-wide + 2, lift + 1, wide, 1), INK)
