class_name TdHazard
extends Node2D
## 地上的攻擊預告，時間到就生效。王的招式都用這個。

signal burst(hazard: TdHazard)

## FIELD：一大片全是紅的，只有幾個圓洞是安全的。
enum Shape { CIRCLE, SECTOR, LANE, SIGHT, FIELD }

const EDGE := TdWarning.EDGE
## 生效前這麼久就停止跟著主角，才躲得掉。
const LOCK := 0.42
## 「所有人轉頭」：邊緣幾對眼睛，每對隔幾個點。
const EYES_EVERY := 6
## FIELD 切成一條一條畫，每條多寬。
const STRIP := 6.0
## 安全的洞口用冷色圈起來，不靠聲音也找得到。
const REFUGE := Color(0.62, 0.95, 1.0, 0.95)
const EYE := Color(1.0, 0.97, 0.9)

var shape := Shape.CIRCLE
var ground := Vector2.ZERO
var aim := Vector2.RIGHT
## 圓的半徑、扇形的半徑，或直線的長度。
var reach := 50.0
var half_angle := 1.0
var half_width := 14.0
var windup := 0.8
var damage := 10.0
var knockback := 180.0
## 為真時生效就會打人；直線衝撞由王自己判斷，設成否。
var hits := true
## 倒戈的敵人放的，不會打到主角，畫成粉紅色。
var is_safe := false
var follow: TdPlayer
## SIGHT 用：看得到的範圍，從 ground 往外一圈。
var outline := PackedVector2Array()
## FIELD 用：安全的洞，x、y 是離中心多遠，z 是半徑。
var holes: Array[Vector3] = []
var age := 0.0

var _is_done := false
var _strips: Array[Rect2] = []
## 眼睛不是紅的，要另外畫，不吃預告的材質。
var _eyes: Node2D


func _init() -> void:
	z_index = -1
	material = TdWarning.paint()


func _ready() -> void:
	if shape == Shape.SIGHT:
		_eyes = Node2D.new()
		_eyes.draw.connect(_draw_eyes)
		add_child(_eyes)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	if _is_done:
		return
	age += delta
	if follow != null and age < windup - LOCK:
		ground = ground.lerp(follow.ground, 1.0 - exp(-7.0 * delta))
	position = TdMap.to_screen(ground).round()
	queue_redraw()
	if age >= windup:
		finish()


func finish() -> void:
	_is_done = true
	var player := get_tree().get_first_node_in_group("td_player") as TdPlayer
	if hits and player != null and covers(player.ground, player.radius):
		strike(player)
	burst.emit(self)
	queue_free()


## 王被打斷時收掉，不會生效。
func cancel() -> void:
	_is_done = true
	queue_free()


func strike(player: TdPlayer) -> void:
	var push := (player.ground - ground).normalized()
	var hit := HitInfo.new()
	hit.amount = damage
	hit.knockback = knockback
	hit.is_around = shape in [Shape.CIRCLE, Shape.FIELD]
	if player.receive(hit, push if push != Vector2.ZERO else aim):
		Feel.freeze(0.06)
		Feel.shake(5.0)


func covers(at: Vector2, body: float) -> bool:
	var offset := at - ground
	match shape:
		Shape.CIRCLE:
			return offset.length() <= reach + body * 0.4
		Shape.SECTOR:
			if offset.length() > reach + body * 0.5:
				return false
			return offset.length() < 8.0 or absf(aim.angle_to(offset)) <= half_angle + 0.06
		Shape.SIGHT:
			return Geometry2D.is_point_in_polygon(offset, outline)
		Shape.FIELD:
			# 站在洞的邊上就算躲到了，不用整個人塞進去。
			var is_out := offset.length() > reach + body * 0.4
			return not is_out and holes.all(func(hole: Vector3) -> bool:
				return offset.distance_to(Vector2(hole.x, hole.y)) > hole.z)
		_:
			var along := offset.dot(aim)
			var side := absf(offset.cross(aim))
			return along >= -body and along <= reach + body and side <= half_width + body * 0.6


func _draw() -> void:
	var part := clampf(age / windup, 0.0, 1.0)
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	match shape:
		Shape.CIRCLE:
			TdWarning.fan(self, reach, PI, aim, part, is_safe)
		Shape.SECTOR:
			TdWarning.fan(self, reach, half_angle, aim, part, is_safe)
		Shape.LANE:
			TdWarning.lane(self, reach, half_width, aim, part, is_safe)
		Shape.SIGHT:
			TdWarning.ring(self, outline, part, is_safe)
			_eyes.queue_redraw()
		Shape.FIELD:
			_draw_field(part)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 有洞的一大片。引擎不會畫破洞的多邊形，切成一條一條，洞的地方跳過。
func _draw_field(part: float) -> void:
	if _strips.is_empty():
		_cut_strips()
	TdWarning.strips(self, _strips, part)
	draw_arc(Vector2.ZERO, reach, 0.0, TAU, 64, EDGE, 1.5)
	for hole: Vector3 in holes:
		draw_arc(Vector2(hole.x, hole.y), hole.z, 0.0, TAU, 40, REFUGE, 2.0)


func _cut_strips() -> void:
	var y := -reach + STRIP * 0.5
	while y < reach:
		var half := sqrt(reach * reach - y * y)
		var gaps: Array[Vector2] = []
		for hole: Vector3 in holes:
			var deep := hole.z * hole.z - (y - hole.y) * (y - hole.y)
			if deep > 0.0:
				gaps.append(Vector2(hole.x - sqrt(deep), hole.x + sqrt(deep)))
		gaps.sort_custom(func(one: Vector2, other: Vector2) -> bool: return one.x < other.x)
		var from := -half
		for gap: Vector2 in gaps:
			if minf(gap.x, half) > from:
				_strips.append(Rect2(from, y - STRIP * 0.5, minf(gap.x, half) - from, STRIP))
			from = maxf(from, gap.y)
		if from < half:
			_strips.append(Rect2(from, y - STRIP * 0.5, half - from, STRIP))
		y += STRIP


## 邊緣的眼睛慢慢睜開，全開的時候就是被看到的時候。
func _draw_eyes() -> void:
	var part := clampf(age / windup, 0.0, 1.0)
	for index: int in range(0, outline.size(), EYES_EVERY):
		var at := (TdActor.GROUND_BASIS * outline[index] + Vector2(0, -20)).round()
		for side: float in [-4.0, 4.0]:
			var tall := maxf(roundf(5.0 * part), 1.0)
			_eyes.draw_rect(Rect2(at + Vector2(side - 2.0, -tall * 0.5), Vector2(4, tall)), EYE)
			if part > 0.5:
				_eyes.draw_rect(Rect2(at + Vector2(side - 1.0, -1), Vector2(2, 2)), Color(0.1, 0.05, 0.1))
