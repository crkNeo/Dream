class_name DreamAtlas
extends Resource
## 一個夢的圖集，由 tools/bake/bake_scene.py 產生，不用手改。

@export_group("物件")
@export var albedo: Texture2D
@export var normal: Texture2D
## 每個像素的高度、角落暗度、自發光。
@export var data: Texture2D
## 每個像素的粗糙度、金屬感、搖晃程度。
@export var extra: Texture2D
@export var noise: Texture2D
## 每個物件從正上方看的頂高與底高，影子用。
@export var blocks: Texture2D

@export_group("地面")
@export var ground_albedo: Texture2D
@export var ground_normal: Texture2D
@export var ground_data: Texture2D
@export var cliff_albedo: Texture2D
@export var cliff_normal: Texture2D

@export_group("位置")
## 名稱 → [圖上 x, y, 寬, 高, 位移 x, 位移 y, 底部格 x, 底部格 y] 的清單。
@export var parts := {}
## 房子名稱 → 亮燈的窗 [哪一面, 沿牆位置, 窗台高, 半寬, 高] 的清單。
@export var lit := {}
## 房子名稱 → 門邊的燈 [哪一面, 沿牆位置] 的清單。
@export var porch := {}
## 名稱 → [影子圖 x, y, 寬, 高, 位移 x, 位移 y]，單位是八分之一格。
@export var block_parts := {}


func has_part(part_name: String) -> bool:
	return parts.has(part_name)
