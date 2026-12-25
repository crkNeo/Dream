class_name TalentTree
extends Resource
## 整棵天賦樹。從中間出發，只能點和已經點過的相連的節點。

const START := &"start"

## 一共最多拿幾點。
@export var cap := 40
## 洗點要多少錢。
@export var wash_cost := 30
@export var nodes: Array[TalentData] = []

var _by_id: Dictionary[StringName, TalentData] = {}
var _near: Dictionary[StringName, Array] = {}


func find(id: StringName) -> TalentData:
	_prepare()
	return _by_id.get(id)


## 相連的節點。
func near(id: StringName) -> Array:
	_prepare()
	return _near.get(id, [])


func _prepare() -> void:
	if not _by_id.is_empty():
		return
	for node: TalentData in nodes:
		_by_id[node.id] = node
		for link: StringName in node.links:
			_near.get_or_add(node.id, []).append(link)
			_near.get_or_add(link, []).append(node.id)
