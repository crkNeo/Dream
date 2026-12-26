class_name FigureSheet
extends Resource
## 角色的動作圖：8 個方向，每一格有顏色圖和法線圖。由 tools/bake_figures.py 產生。

const DIRECTIONS := 8

@export var color: Texture2D
@export var normal: Texture2D
@export var cell := 88
## 腳底在格子裡的位置。
@export var origin := Vector2.ZERO
@export var columns := 44
## 圖裡存了幾個方向。不會轉身的東西只存 1 個，省七份顯示記憶體。
@export var directions := DIRECTIONS
## 動作名稱 → [起始格, 格數, 是否循環]。
@export var actions := {}
## 動作名稱 → 每一格的提燈位置 [右, 前, 高]。沒有提燈的角色是空的。
@export var lamps := {}


func count(action: String) -> int:
	return actions[action][1]


## 進度 0 到 1 換算成第幾格。
func frame_at(action: String, progress: float) -> int:
	var total := count(action)
	var index := int(progress * total)
	return posmod(index, total) if actions[action][2] else clampi(index, 0, total - 1)


## 地面方向換算成 8 個方向之一。
static func direction_of(aim: Vector2) -> int:
	return posmod(roundi((aim.angle() + PI * 0.25) / (PI * 0.25)), DIRECTIONS)


## 反過來：第幾個方向，換成地面方向。
static func aim_of(direction: int) -> Vector2:
	return Vector2.from_angle((direction - 1) * PI * 0.25)


func region(action: String, frame: int, direction: int) -> Rect2:
	var first: int = actions[action][0]
	var index := (first + frame) * directions + direction % directions
	var at := Vector2(index % columns, index / columns) * cell
	return Rect2(at, Vector2.ONE * cell)


## 提燈離腳底多遠：x、y 是地面座標，z 是高度。
func lamp_at(action: String, frame: int, direction: int) -> Vector3:
	var spots: Array = lamps.get(action, [])
	if spots.is_empty():
		return Vector3(0, 0, 15)
	var spot: Array = spots[frame * directions + direction % directions]
	var right: float = spot[0]
	var front: float = spot[1]
	return Vector3((right + front) * 0.7071, (front - right) * 0.7071, maxf(spot[2], 6.0))
