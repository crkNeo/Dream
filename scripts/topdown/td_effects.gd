class_name TdEffects
extends Node2D
## 戰鬥特效：火星、碎影、光弧、殘影。特效本身也是光源，會照亮周圍。

const SLASH := preload("res://shaders/dream_slash.gdshader")
const NOISE := preload("res://art/figures/noise.png")
const MAX_SPARKS := 900
const MAX_PILLARS := 6
const GROUP := &"td_effects"
const HOT: Array[Color] = [
	Color(1.0, 0.9, 0.6), Color(1.0, 0.62, 0.25), Color(1.0, 0.4, 0.3)
]
const ASH: Array[Color] = [
	Color(0.75, 0.4, 1.0), Color(1.0, 0.65, 0.4), Color(0.5, 0.3, 0.8)
]

const INK: Array[Color] = [
	Color(0.5, 0.28, 0.9), Color(0.3, 0.16, 0.6), Color(0.75, 0.5, 1.0)
]

var world: Node2D
var lights: DreamLights
var map: TdMap
var fear := TdFearEffects.new(self)
var love := TdLoveEffects.new(self)
var steps := TdStepEffects.new(self)
var mobs := TdMobEffects.new(self)
var pawn := TdPawnEffects.new(self)

var _sparks: Array[Spark] = []


## 一顆像素火星。ground 是地面座標，lift 是離地高度。
class Spark:
	var ground := Vector2.ZERO
	var speed := Vector2.ZERO
	var lift := 0.0
	var rise := 0.0
	var fall := 220.0
	var life := 0.3
	var full := 0.3
	var color := Color.WHITE
	var size := 1.0


func _ready() -> void:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	for index: int in range(_sparks.size() - 1, -1, -1):
		var spark := _sparks[index]
		spark.life -= delta
		if spark.life <= 0.0:
			_sparks.remove_at(index)
			continue
		spark.ground += spark.speed * delta
		spark.speed *= maxf(1.0 - 2.4 * delta, 0.0)
		spark.lift += spark.rise * delta
		spark.rise -= spark.fall * delta
		if spark.lift < 0.0:
			spark.lift = 0.0
			spark.rise *= -0.4
			spark.speed *= 0.6
	queue_redraw()


func _draw() -> void:
	for spark: Spark in _sparks:
		var at := (TdMap.to_screen(spark.ground) - Vector2(0, spark.lift)).round()
		var fade := minf(spark.life / spark.full * 1.6, 1.0)
		draw_rect(Rect2(at, Vector2.ONE * spark.size), Color(spark.color, fade))


## 清掉所有還在播的特效。
func clear() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		node.queue_free()
	_sparks.clear()
	queue_redraw()


func hit(at: Vector2, direction: Vector2, is_crit: bool) -> void:
	for index: int in 16 if is_crit else 9:
		var way := direction.rotated(randfn(0.0, 0.55))
		var spark := add_spark(at, HOT.pick_random(), randf_range(0.15, 0.42))
		spark.speed = way * randf_range(90.0, 420.0 if is_crit else 300.0)
		spark.lift = randf_range(14.0, 26.0)
		spark.rise = randf_range(10.0, 80.0)
	var tint := Color(1.0, 0.8, 0.5) if is_crit else Color(1.0, 0.7, 0.4)
	lights.flash(at, tint, 116.0 if is_crit else 84.0, 1.5, 0.13)


## 敵人散成碎影。
func vanish(at: Vector2, body_radius: float, tall: float) -> void:
	for index: int in int(tall * 1.2):
		var way := Vector2.from_angle(randf() * TAU)
		var spark := add_spark(at + way * randf() * body_radius, ASH.pick_random(), randf_range(0.5, 1.2))
		spark.speed = way * randf_range(0.0, 34.0)
		spark.lift = randf_range(4.0, tall)
		spark.rise = randf_range(12.0, 46.0)
		spark.fall = -22.0
	lights.flash(at, Color(0.7, 0.38, 1.0), 100.0, 0.8, 0.45)


## 所有特效節點都從這裡放進場景，離開夢境時才能一次清掉。
func place(node: Node2D) -> void:
	node.add_to_group(GROUP)
	world.add_child(node)


## 還在播的某一種特效有幾個。
func _alive(is_kind: Callable) -> int:
	var total := 0
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if not node.is_queued_for_deletion() and is_kind.call(node):
			total += 1
	return total


## 貼地的衝擊波。half_angle 大於 PI 就是整圈。
func burst(at: Vector2, reach: float, seconds: float, aim := 0.0, half_angle := 4.0) -> TdBurst:
	# 同時炸越多個，每個就越淡，疊在一起才不會變成一片白。
	var others := _alive(func(node: Node) -> bool: return node is TdBurst)
	var wave := TdBurst.new()
	wave.reach = reach
	wave.dim(1.0 / (1.0 + 0.3 * others) * (1.0 if Feel.flash_enabled else 0.4))
	wave.full = seconds
	wave.wave.set_shader_parameter("aim", aim)
	wave.wave.set_shader_parameter("half_angle", half_angle)
	wave.position = spot_of(at)
	place(wave)
	return wave


func pillar(at: Vector2, wide: float, tall: float, seconds: float) -> TdPillar:
	if _alive(func(node: Node) -> bool: return node is TdPillar) >= MAX_PILLARS:
		return null
	var column := TdPillar.new()
	column.wide = wide
	column.tall = tall
	column.full = seconds
	column.position = spot_of(at)
	place(column)
	return column


func hand(at: Vector2, delay: float, life: float, height: float) -> void:
	var arm := TdHand.new()
	arm.delay = delay
	arm.life = life
	arm.height = height
	arm.flipped = randf() < 0.5
	arm.position = spot_of(at)
	place(arm)


## 地面座標換成畫面位置。馬路比較低，特效要跟著沉下去。
func spot_of(at: Vector2) -> Vector2:
	return (TdMap.to_screen(at) + Vector2(0, map.drop_at(at) if map != null else 0.0)).round()


## 黑影冒出來，影子往上飄。
func ink(at: Vector2, spread: float, amount: int) -> void:
	for index: int in amount:
		var way := Vector2.from_angle(randf() * TAU)
		var life := randf_range(0.5, 1.1)
		var spark := add_spark(at + way * sqrt(randf()) * spread, INK.pick_random(), life)
		spark.speed = way * randf_range(0.0, 20.0)
		spark.rise = randf_range(14.0, 44.0)
		spark.fall = -18.0


## 第三段砸地或衝撞揚起的灰塵。
func dust(at: Vector2, amount: int) -> void:
	for index: int in amount:
		var way := Vector2.from_angle(randf() * TAU)
		var color := Color(1.0, 0.75, 0.4) if index % 3 == 0 else Color(0.42, 0.38, 0.52)
		var spark := add_spark(at, color, randf_range(0.25, 0.6))
		spark.speed = way * randf_range(30.0, 170.0)
		spark.lift = 2.0
		spark.rise = randf_range(20.0, 75.0)


## 提燈揮打的光弧。step_index 雙數往回掃。
func slash(actor: TdActor, step: AttackStep, half_angle: float, step_index: int) -> void:
	var arc := ShaderMaterial.new()
	arc.shader = SLASH
	arc.set_shader_parameter("noise_tex", NOISE)
	arc.set_shader_parameter("aim", actor.aim.angle())
	arc.set_shader_parameter("reach", step.reach + 4.0)
	arc.set_shader_parameter("half_angle", half_angle)
	arc.set_shader_parameter("turn", -1.0 if step_index == 1 else 1.0)
	arc.set_shader_parameter("heavy", 1.0 if step.staggers else 0.0)
	var fx := TdSlash.new()
	fx.arc = arc
	fx.reach = step.reach + 8.0
	fx.lift = 5.0 if step.staggers else 14.0
	fx.full = 0.34 if step.staggers else 0.26
	# 朝畫面下方揮時蓋在身體前面，朝上揮時在後面。
	var is_front := TdMap.to_screen(actor.aim).y >= 0.0
	fx.position = actor.position + Vector2(0, 2.0 if is_front else -2.0)
	place(fx)


## 閃避留下藍色殘影，追擊留下紫色的。
func ghost(actor: TdActor, base: ShaderMaterial, tint := Color(0.45, 0.62, 1.0)) -> void:
	var shade := TdGhost.new()
	shade.tint = tint
	shade.texture = actor.figure.texture
	shade.centered = false
	shade.region_enabled = true
	shade.region_rect = actor.figure.region_rect
	shade.offset = actor.figure.offset
	shade.position = actor.position + Vector2(0, -1)
	shade.material = base
	place(shade)


func add_spark(at: Vector2, color: Color, life: float) -> Spark:
	var spark := Spark.new()
	spark.ground = at
	spark.color = color
	spark.life = life
	spark.full = life
	spark.size = 2.0 if randf() < 0.3 else 1.0
	if _sparks.size() >= MAX_SPARKS:
		_sparks.remove_at(0)
	_sparks.append(spark)
	return spark
