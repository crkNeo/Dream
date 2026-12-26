class_name TdDouble
extends TdEnemy
## 「認不得的人」分出來的假的。碰一下就散成便條，不算打中，也不算打倒。
## 由王帶著動，自己不會想事情。

signal mistaken(at: Vector2)

## 半血後假的腳下沒有影子，只有真的有。
var has_shadow := true


static func create(king: TdBoss, at: Vector2) -> TdDouble:
	var double := TdDouble.new()
	double.kind = Kind.GUARD
	double.map = king.map
	double.radius = king.radius
	double.tall = king.tall
	double.max_health = 1.0
	double.state = State.APPROACH
	double.place(at)
	double._bar.visible = false
	double.dress(king.sheet, king.figure.material.duplicate() as ShaderMaterial)
	double.set_effect(&"white", 0.0)
	double.set_effect_color(&"outline_light", Vector3.ZERO)
	return double


## 進場景時引擎會把更新打開，要在這之後關掉，不然每個畫面會走兩次。
func _ready() -> void:
	super._ready()
	set_physics_process(false)


## 收掉，不會爆開。
func fade_out() -> void:
	health = 0.0
	_enter(State.DEAD)


func receive(hit: HitInfo, _direction: Vector2) -> bool:
	# 受傷時震開敵人沒有傷害，不算打到。
	if is_alive() and hit.amount > 0.0:
		fade_out()
		mistaken.emit(ground)
	return false


## 不會受到持續傷害，也不會恐慌或著迷，不然一看就知道是假的。
func hurt_quietly(_amount: float) -> void:
	pass


func add_panic(_stacks: int, _amount: float, _extra: float = 0.0) -> void:
	pass


func catch_panic(_layers: Array[Vector2], _extra: float = 0.0) -> void:
	pass


func add_charm(_amount: float, _extra: float = 0.0) -> void:
	pass


func walk(motion: Vector2) -> void:
	var before := ground
	shift(motion)
	_walk_phase += ground.distance_to(before) / 92.0


func _think(_delta: float, _player: TdPlayer) -> void:
	if state == State.DEAD and state_time > death_time:
		queue_free()


func is_warning() -> bool:
	return false


func _draw() -> void:
	if has_shadow and is_alive():
		_draw_shadow()


func _animate() -> void:
	show_frame("walk", _walk_phase)
	if state == State.DEAD:
		set_effect(&"dissolve", clampf(state_time / 0.5, 0.0, 1.0))
