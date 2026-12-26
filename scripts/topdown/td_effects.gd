class_name TdEffects
extends Node2D
## 戰鬥特效的底層：火星、碎片、衝擊波、光弧、殘影、地上的痕跡。特效本身也是光源，會照亮周圍。
## 每一招長什麼樣子寫在旁邊幾個檔案：td_cast_effects.gd 是起手、命中和閃避，其他照招式和王分。
## 紅色留給敵人的攻擊預告，這裡一律不用。

const SLASH := preload("res://shaders/dream_slash.gdshader")
const NOISE := preload("res://art/figures/noise.png")
const MAX_SPARKS := 500
const MAX_PILLARS := 6
## 同時在場的碎片最多幾把，超過就收掉最早的。
const MAX_SPRAYS := 44
const GROUP := &"td_effects"
const HOT: Array[Color] = [
	Color(1.0, 0.94, 0.7), Color(1.0, 0.72, 0.3), Color(0.72, 0.4, 0.78)
]
const ASH: Array[Color] = [
	Color(0.78, 0.5, 1.0), Color(1.0, 0.78, 0.5), Color(0.42, 0.26, 0.74)
]

const INK: Array[Color] = [
	Color(0.5, 0.28, 0.9), Color(0.3, 0.16, 0.6), Color(0.75, 0.5, 1.0)
]
## 影子散開的煙，暗到看得出是影子。
const MURK: Array[Color] = [
	Color(0.3, 0.16, 0.56), Color(0.14, 0.07, 0.26), Color(0.08, 0.04, 0.16)
]
const EARTH: Array[Color] = [
	Color(0.62, 0.56, 0.68), Color(0.42, 0.37, 0.52), Color(0.25, 0.21, 0.36)
]

static var _additive: CanvasItemMaterial

var world: Node2D:
	set(value):
		world = value
		cast.watch(value)
var lights: DreamLights
var map: TdMap
var cast := TdCastEffects.new(self)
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


## 發光的特效共用同一份「疊加上去」的材質。
static func additive() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive


func _ready() -> void:
	material = additive()


func _physics_process(_delta: float) -> void:
	if not Feel.is_frozen():
		cast.tick()
		steps.tick()


func _process(delta: float) -> void:
	if Feel.is_frozen() or _sparks.is_empty():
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
		# 飛得快的拖一條尾巴。
		var tail := (TdMap.to_screen(spark.speed) - Vector2(0, spark.rise)) * 0.03
		if tail.length() > 2.0:
			draw_line(at - tail, at, Color(spark.color, fade * 0.55), spark.size)
		draw_rect(Rect2(at, Vector2.ONE * spark.size), Color(spark.color, fade))


## 清掉所有還在播的特效。
func clear() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		node.queue_free()
	_sparks.clear()
	cast.forget()
	queue_redraw()


## 打中敵人。是哪一招打的，td_cast_effects.gd 會記得。
func hit(at: Vector2, direction: Vector2, is_crit: bool) -> void:
	cast.impact(at, direction, is_crit)


## 敵人散掉：先往裡一縮，再化成一片一片往上飄的影子，地上留一灘慢慢乾掉。
func vanish(at: Vector2, body_radius: float, tall: float) -> void:
	Sounds.play(&"vanish")
	burst(at, body_radius * 3.4, 0.24).pull_in().paint(INK[1], ASH[0], Color.WHITE)
	stain(at, TdStain.Kind.INK, body_radius * 2.4, 2.2, Color(0.07, 0.03, 0.14), ASH[0])
	var up := {
		cone = PI, spread = body_radius, lift = Vector2(2.0, tall), speed = Vector2(2.0, 34.0),
		rise = Vector2(8.0, 44.0), fall = -26.0, stagger = 0.4,
	}
	spray(at, TdSpray.Kind.PETAL, int(tall * 0.7), [ASH[0], INK[1], INK[2]], up.merged({
		life = Vector2(0.5, 1.2), size = Vector2(2.5, 5.5), glow = 0.4,
	}))
	spray(at, TdSpray.Kind.SMOKE, 9, MURK, up.merged({
		life = Vector2(0.4, 0.8), size = Vector2(12.0, 24.0),
	}))
	spray(at, TdSpray.Kind.STAR, 7, [Color.WHITE, ASH[1], ASH[0]], up.merged({
		life = Vector2(0.6, 1.4), stagger = 0.5,
	}))
	lights.flash(at, Color(0.7, 0.38, 1.0), 110.0, 1.0, 0.45)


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


## 噴出一把碎片。colors 依序是亮、中、暗；more 改掉這種碎片平常的飛法，名字看 dream_spray.gdshader。
func spray(
	at: Vector2, kind: TdSpray.Kind, amount: int, colors: Array[Color], more := {}
) -> TdSpray:
	var oldest: Node = null
	var total := 0
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node is TdSpray and not node.is_queued_for_deletion():
			total += 1
			oldest = node if oldest == null else oldest
	if total >= MAX_SPRAYS:
		oldest.queue_free()
	var pieces := TdSpray.create(kind, amount, colors, more)
	pieces.position = spot_of(at)
	place(pieces)
	return pieces


## 在地上留下痕跡。
func stain(
	at: Vector2, kind: TdStain.Kind, reach: float, seconds: float, body: Color, ember: Color
) -> TdStain:
	var mark := TdStain.create(kind, reach, seconds, body, ember)
	mark.position = spot_of(at)
	place(mark)
	return mark


## 命中的亮光。way 是地面方向，lift 是離地多高。
func flare(
	at: Vector2, way: Vector2, size: float, tint: Color, is_big := false, lift := 20.0
) -> void:
	var star := TdFlare.new()
	star.way = TdMap.to_screen(way).normalized() if way != Vector2.ZERO else Vector2.RIGHT
	star.size = size
	star.tint = tint
	star.is_big = is_big
	star.position = spot_of(at) - Vector2(0, lift)
	place(star)


## 一段連續圖。lift 是離地多高，0 就是貼在地上。
func book(
	at: Vector2, kind: TdFlipbook.Kind, wide: float, seconds: float, color: Color, lift := 0.0
) -> void:
	var pages := TdFlipbook.create(kind, wide, seconds, color, lift == 0.0)
	pages.position = spot_of(at) - Vector2(0, lift)
	place(pages)


## 過一會兒再做一件事。換地圖或離開夢境時跟著特效一起取消。
func later(seconds: float, what: Callable) -> void:
	var wait := Node2D.new()
	place(wait)
	var tween := wait.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(what)
	tween.tween_callback(wait.queue_free)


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


## 砸地或衝撞揚起的灰塵：煙往外滾，石子跳起來。
func dust(at: Vector2, amount: int) -> void:
	var power := clampf(amount / 20.0, 0.35, 1.5)
	spray(at, TdSpray.Kind.SMOKE, 3 + amount / 3, EARTH, {
		speed = Vector2(20.0, 130.0) * power, lift = Vector2(0.0, 5.0), rise = Vector2(4.0, 22.0),
		size = Vector2(9.0, 20.0) * (0.6 + 0.4 * power),
	})
	if amount >= 10:
		spray(at, TdSpray.Kind.CHUNK, amount / 2, EARTH, {
			speed = Vector2(20.0, 150.0) * power, lift = Vector2(0.0, 4.0),
			rise = Vector2(60.0, 150.0) * power, size = Vector2(2.0, 4.5),
		})


## 提燈揮打的光弧。step_index 雙數往回掃。
func slash(actor: TdActor, step: AttackStep, half_angle: float, step_index: int) -> void:
	var fx := sweep(
		actor, step.reach, half_angle, -1.0 if step_index == 1 else 1.0, step.staggers
	)
	place(fx)
	cast.swing(actor, step, half_angle)


## 做一道光弧，還沒放進場景，顏色可以再改。
func sweep(
	actor: TdActor, reach: float, half_angle: float, turn: float, is_heavy: bool
) -> TdSlash:
	var arc := ShaderMaterial.new()
	arc.shader = SLASH
	arc.set_shader_parameter("noise_tex", NOISE)
	arc.set_shader_parameter("aim", actor.aim.angle())
	arc.set_shader_parameter("reach", reach + 4.0)
	arc.set_shader_parameter("half_angle", half_angle)
	arc.set_shader_parameter("turn", turn)
	arc.set_shader_parameter("heavy", 1.0 if is_heavy else 0.0)
	arc.set_shader_parameter("phase", randf())
	var fx := TdSlash.new()
	fx.arc = arc
	fx.reach = reach + 8.0
	fx.lift = 5.0 if is_heavy else 14.0
	fx.full = 0.52 if is_heavy else 0.34
	# 朝畫面下方揮時蓋在身體前面，朝上揮時在後面。
	var is_front := TdMap.to_screen(actor.aim).y >= 0.0
	fx.position = actor.position + Vector2(0, 2.0 if is_front else -2.0)
	return fx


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
