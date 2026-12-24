class_name DreamTheme
extends Resource
## 一個夢的地圖設定：有哪些地塊、怎麼連、什麼顏色。

@export var title := ""
@export var chunks: Array[DreamChunk] = []
## 每一區的名字與用途，寫法是「名字:用途」。
@export var areas := PackedStringArray()
## 哪兩區相連。「名字-名字」直接相接，「名字~名字」中間用一座橋。
@export var links := PackedStringArray()
## 沒有相連的區至少隔幾格。
@export_range(0, 6) var spacing := 0

@export_group("王")
@export var arena: DreamChunk
@export var boss: BossData

@export_group("")
## 有圖集就用正式場景與光影，沒有就畫成灰模。
@export var atlas: DreamAtlas

@export_group("顏色")
@export var ground := Color(0.17, 0.16, 0.25)
@export var ground_alt := Color(0.19, 0.18, 0.28)
@export var edge_left := Color(0.1, 0.09, 0.17)
@export var edge_right := Color(0.075, 0.07, 0.13)
@export var building := Color(0.27, 0.25, 0.38)
@export var plant := Color(0.17, 0.26, 0.27)
@export var low := Color(0.36, 0.27, 0.36)
@export var light := Color(1.0, 0.81, 0.45)
@export var sky := Color(0.055, 0.05, 0.09)
## 地面邊緣往下延伸多深。
@export var edge_depth := 26.0


func chunks_for(role: String) -> Array[DreamChunk]:
	var found: Array[DreamChunk] = []
	for chunk: DreamChunk in chunks:
		if chunk.role == role:
			found.append(chunk)
	return found
