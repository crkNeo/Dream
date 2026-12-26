class_name DreamChunk
extends Resource
## 夢的一塊地。用文字畫，每個字是一格。
##
## 地形：. 地面　, 鋪石小徑　_ 空的（夢的邊界）　# 高牆或房子　t 樹　l 路燈　c 矮障礙（不擋視線）　r 只屬於這位客人的東西　b 長椅
## 標記：= 橋面　e 一群敵人　s 碎屑　S 起點　X 離開的門　G 守門的敵人
##
## 邊上連續 4 格以上的地面，就是可以和別塊接起來的開口。

const OPENING := 4

@export var title := ""
## 用在哪裡：start 起點、path 主路、hub 大廳、branch 岔路盡頭、bridge 橋、exit 出口、arena 王的場地。
@export_enum("start", "path", "hub", "branch", "bridge", "exit", "arena") var role := "path"
@export_multiline var layout := ""

@export_group("外觀")
## 地面材質。
@export_enum("walk", "road", "lot", "grass", "brick", "sand") var surface := "road"
## 地上的標線：lane 中線、crosswalk 斑馬線、parking 停車格。
@export_enum("none", "lane", "crosswalk", "parking") var marking := "none"
## 靠邊界的地方圍起籬笆。
@export var fenced := false


func rows() -> PackedStringArray:
	return layout.strip_edges().split("\n")


func size() -> Vector2i:
	var lines := rows()
	return Vector2i(lines[0].length(), lines.size())


## 找出四個邊上的開口，交給 Edgar 決定怎麼接。
func openings() -> Array[DoorLineGrid2D]:
	var lines := rows()
	var area := size()
	var top := lines[0]
	var bottom := lines[area.y - 1]
	var left := ""
	var right := ""
	for line: String in lines:
		left += line[0]
		right += line[area.x - 1]
	var found: Array[DoorLineGrid2D] = []
	_find_openings(found, top, Vector2i(0, 0), Vector2i(1, 0))
	_find_openings(found, bottom, Vector2i(0, area.y), Vector2i(1, 0))
	_find_openings(found, left, Vector2i(0, 0), Vector2i(0, 1))
	_find_openings(found, right, Vector2i(area.x, 0), Vector2i(0, 1))
	return found


func _find_openings(
	found: Array[DoorLineGrid2D], edge: String, origin: Vector2i, step: Vector2i
) -> void:
	var direction := (
		OrthogonalLineGrid2D.Direction.RIGHT if step.x == 1 else OrthogonalLineGrid2D.Direction.TOP
	)
	var begin := -1
	for index: int in edge.length() + 1:
		var is_open := index < edge.length() and edge[index] in ".,"
		if is_open and begin < 0:
			begin = index
		elif not is_open and begin >= 0:
			if index - begin >= OPENING:
				var line := OrthogonalLineGrid2D.new(
					origin + step * begin, origin + step * (index - OPENING), direction
				)
				found.append(DoorLineGrid2D.new(line, OPENING))
			begin = -1
