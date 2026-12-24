class_name TdGhost
extends Sprite2D
## 閃避和追擊的殘影，很快淡掉。

const LIFE := 0.26

var tint := Color(0.45, 0.62, 1.0)

var _age := 0.0


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var fading := Vector4(tint.r, tint.g, tint.b, 0.5 * tint.a * (1.0 - _age / LIFE))
	(material as ShaderMaterial).set_shader_parameter("ghost", fading)
