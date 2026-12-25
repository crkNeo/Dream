class_name TdPool
extends Node2D
## 地上的一灘黑影。站在裡面會持續受傷、疊恐慌，並沾上黑影。

const SHADER := preload("res://shaders/dream_pool.gdshader")
const GROW := 0.3
const FADE := 0.6
const PULSE := 0.25
## 離開黑影後，還會沾著多久。
const STAIN_TIME := 1.0
## 一圈波紋盪多久。
const BEAT := 0.55

var skill: Skill
var ground := Vector2.ZERO
var age := 0.0

var _stride := 0.0
var _pulse_left := 0.0
var _beat := 0.0
var _map: TdMap
## 每隻敵人下一次疊恐慌的時間。一踩進來就先疊一層。
var _next_panic: Dictionary[int, float] = {}
var _ink := ShaderMaterial.new()


func _init() -> void:
	# 壓在地面上、敵人的攻擊預告下面，預告才不會被蓋住。
	z_index = -2
	_ink.shader = SHADER
	_ink.set_shader_parameter("noise_tex", TdEffects.NOISE)
	material = _ink


func place_at(at: Vector2, map: TdMap) -> void:
	ground = at
	_map = map
	position = TdMap.to_screen(at).round()
	if map != null:
		position.y += map.drop_at(at)


func radius_px() -> float:
	return skill.reach()


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	if age == 0.0:
		_stride = skill.stride
	age += delta
	_beat = maxf(_beat - delta / BEAT, 0.0)
	_ink.set_shader_parameter("beat", _beat)
	_ink.set_shader_parameter("clock", age)
	_ink.set_shader_parameter("reach", radius_px())
	_ink.set_shader_parameter("open", clampf(age / GROW, 0.0, 1.0))
	var left := skill.data.duration - age
	_ink.set_shader_parameter("fade", clampf(left / FADE + 1.0, 0.0, 1.0))
	if left <= -FADE:
		queue_free()
		return
	if left <= 0.0:
		return
	_pulse_left -= delta
	if _pulse_left > 0.0:
		return
	_pulse_left += PULSE
	for actor: TdActor in skill.owner.living_enemies():
		var enemy := actor as TdEnemy
		if enemy == null or enemy.ground.distance_to(ground) > radius_px() + enemy.radius * 0.5:
			continue
		# 房子另一邊的敵人碰不到。
		if _map != null and not _map.has_sight(ground, enemy.ground):
			continue
		_pulse_on(enemy)


## 每跳都和一般命中吃一樣的天賦和輔助，只是不擊退、不會爆擊。
func _pulse_on(enemy: TdEnemy) -> void:
	var talents := skill.owner.talents
	var hit := HitInfo.new()
	hit.increased = talents.increase(skill.data.style)
	var strength := skill.data.power * skill.links().power()
	hit.amount = PULSE * Damage.base_amount(
		skill.owner.weapon(), strength, hit.increased, [_stride], skill.cast_power
	)
	talents.roll_crit(hit, 0.0, 1.0)
	Trigger.dress(skill, hit)
	var before := Trigger.ails_of(enemy)
	skill.owner.bless(enemy, hit, PULSE)
	enemy.stain(STAIN_TIME)
	# 恐慌照一秒的傷害算。自己帶的和輔助給的，每秒各疊一次。
	var scare := hit.amount / PULSE * hit.panic_power
	enemy.add_panic(hit.panic, scare, hit.panic_extra)
	var id := enemy.get_instance_id()
	if age >= _next_panic.get(id, 0.0) - 0.001:
		_next_panic[id] = age + 1.0
		enemy.add_panic(skill.data.panic, scare, hit.panic_extra)
		enemy.add_panic(int(hit.fear > 0.0), scare * hit.fear, hit.panic_extra)
		_beat = 1.0
		skill.owner.shadow_grabbed.emit(enemy)
	if enemy.shield <= 0.0:
		enemy.add_charm(hit.charm, hit.charm_extra)
	enemy.light_fuse(hit.burst)
	Trigger.mark(enemy, hit)
	enemy.hurt_quietly(hit.amount)
	Trigger.notice(enemy, hit, before)


func _draw() -> void:
	var half := Vector2(radius_px() * 1.82, radius_px() * 0.91)
	draw_rect(Rect2(-half, half * 2.0), Color.WHITE)
