class_name DreamLights
extends Node
## 管理整張夢的光。每個畫面挑出最近的燈，寫進小貼圖交給著色器。

const MAX_LIGHTS := 44
## 閃光最多同時幾個，太多會把路燈擠掉。
const MAX_FLASHES := 10
const MAX_BODIES := 16
const LIGHT_SLOTS := 48
## 貼圖最後兩欄放整體設定，和 dream_light.gdshaderinc 一致。
const COUNT_SLOT := 47
const AMBIENT_SLOT := 46
const NIGHT := Color(0.036, 0.053, 0.125)
const MOON := Color(0.085, 0.16, 0.38)
const GROUND := preload("res://shaders/dream_ground.gdshader")
const SPRITE := preload("res://shaders/dream_sprite.gdshader")
const FIGURE := preload("res://shaders/dream_figure.gdshader")
const FOG := preload("res://shaders/dream_fog.gdshader")

var ground_material := ShaderMaterial.new()
var sprite_material := ShaderMaterial.new()
var fog_material := ShaderMaterial.new()
var is_enabled := true
## 夢的規則「越來越暗」：除了手上和地上要看得到的光，其他乘上這個。
var dim := 1.0
## 月光另外暗。夢本來就黑的時候留多一點，路邊和東西的輪廓才還在。
var moon_dim := 1.0
## 最近的幾盞燈才算影子，其餘只算遠近。低階電腦可以調低。
var shadow_lights := MAX_LIGHTS
## 這個畫面放不下而沒算的燈。
var skipped_count := 0
var used_count := 0

var _lamps: Array[DreamLamp] = []
var _flashes: Array[DreamLamp] = []
var _light_image := Image.create_empty(LIGHT_SLOTS, 3, false, Image.FORMAT_RGBAF)
var _body_image := Image.create_empty(MAX_BODIES, 1, false, Image.FORMAT_RGBAF)
var _light_texture: ImageTexture
var _ambient := NIGHT
var _moon := MOON
var _body_texture: ImageTexture
var _block_texture: ImageTexture
var _noise: Texture2D
## 沒有場景美術的夢用這組：沒有燈，環境全亮。
var _flat_lights: ImageTexture
var _flat_blocks: ImageTexture
var _time := 0.0


func _init() -> void:
	_light_texture = ImageTexture.create_from_image(_light_image)
	_body_texture = ImageTexture.create_from_image(_body_image)
	ground_material.shader = GROUND
	sprite_material.shader = SPRITE
	fog_material.shader = FOG
	var flat := Image.create_empty(LIGHT_SLOTS, 3, false, Image.FORMAT_RGBAF)
	flat.set_pixel(AMBIENT_SLOT, 0, Color(0.6, 0.6, 0.68))
	_flat_lights = ImageTexture.create_from_image(flat)
	_flat_blocks = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RG8))
	for item: ShaderMaterial in _materials():
		item.set_shader_parameter("light_tex", _light_texture)
		item.set_shader_parameter("body_tex", _body_texture)


## 換一張夢時呼叫。
func begin(atlas: DreamAtlas, cells: Image, blocks: Image) -> void:
	_lamps.clear()
	_flashes.clear()
	_block_texture = ImageTexture.create_from_image(blocks)
	_noise = atlas.noise
	for item: ShaderMaterial in _materials():
		item.set_shader_parameter("noise_tex", atlas.noise)
		item.set_shader_parameter("block_tex", _block_texture)
	ground_material.set_shader_parameter("cell_tex", ImageTexture.create_from_image(cells))
	ground_material.set_shader_parameter("ground_albedo", atlas.ground_albedo)
	ground_material.set_shader_parameter("ground_normal", atlas.ground_normal)
	ground_material.set_shader_parameter("ground_data", atlas.ground_data)
	ground_material.set_shader_parameter("cliff_albedo", atlas.cliff_albedo)
	ground_material.set_shader_parameter("cliff_normal", atlas.cliff_normal)
	sprite_material.set_shader_parameter("normal_tex", atlas.normal)
	sprite_material.set_shader_parameter("data_tex", atlas.data)
	sprite_material.set_shader_parameter("extra_tex", atlas.extra)


## 給一個角色用的材質。is_lit 為否時不受光影影響。
func figure_material(sheet: FigureSheet, is_lit: bool) -> ShaderMaterial:
	var item := ShaderMaterial.new()
	item.shader = FIGURE
	item.set_shader_parameter("normal_tex", sheet.normal)
	item.set_shader_parameter("body_tex", _body_texture)
	item.set_shader_parameter("noise_tex", _noise if is_lit else TdEffects.NOISE)
	item.set_shader_parameter("light_tex", _light_texture if is_lit else _flat_lights)
	item.set_shader_parameter("block_tex", _block_texture if is_lit else _flat_blocks)
	return item


func add(lamp: DreamLamp) -> DreamLamp:
	_lamps.append(lamp)
	return lamp


## 短暫的閃光，例如命中時。
func flash(at: Vector2, tint: Color, reach: float, power: float, seconds: float) -> void:
	var strength := power if Feel.flash_enabled else power * 0.3
	# 很近、幾乎同時的閃光合成一個，不然連鎖時會一直閃。
	for other: DreamLamp in _flashes:
		var is_fresh := other.full_life - other.life < 0.15
		if is_fresh and other.ground.distance_to(at) < 48.0:
			if strength > other.energy:
				other.energy = strength
				other.radius = maxf(other.radius, reach)
				other.color = tint
			return
	var lamp := DreamLamp.create(at, 22.0, reach, tint, strength)
	lamp.life = seconds
	lamp.full_life = seconds
	if _flashes.size() >= MAX_FLASHES:
		_flashes.pop_front()
	_flashes.append(lamp)


func lamp_count() -> int:
	return _lamps.size()


## carried 是一定要畫的燈（提燈、出口、碎屑），bodies 是會擋光的角色。
func tick(
	delta: float, view_center: Vector2, carried: Array[DreamLamp], bodies: Array[Vector4]
) -> void:
	_time += delta
	for lamp: DreamLamp in _flashes.duplicate():
		# 命中停頓時閃光也停在最亮。
		lamp.life -= 0.0 if Feel.is_frozen() else delta
		if lamp.life <= 0.0:
			_flashes.erase(lamp)

	var chosen: Array[DreamLamp] = []
	chosen.append_array(carried)
	chosen.append_array(_flashes)
	var bright_count := chosen.size()
	var room_left := MAX_LIGHTS - bright_count
	var near := _nearest(view_center)
	skipped_count = maxi(near.size() - room_left, 0)
	chosen.append_array(near.slice(0, maxi(room_left, 0)))
	used_count = mini(chosen.size(), MAX_LIGHTS)
	for index: int in used_count:
		var lamp := chosen[index]
		var place := Color(lamp.ground.x, lamp.ground.y, lamp.height, lamp.radius)
		var tint := Color(
			lamp.color.r, lamp.color.g, lamp.color.b, lamp.energy * lamp.power_at(_time)
		)
		if index >= bright_count:
			tint.a *= dim
		_light_image.set_pixel(index, 0, place)
		_light_image.set_pixel(index, 1, tint)
		_light_image.set_pixel(index, 2, Color(lamp.kind, lamp.pane.x, lamp.pane.y, 0.0))
	ground_material.set_shader_parameter("view_center", view_center)
	sprite_material.set_shader_parameter("dim", dim)
	var body_count := mini(bodies.size(), MAX_BODIES)
	var shown := used_count if is_enabled else 0
	_light_image.set_pixel(COUNT_SLOT, 0, Color(shown, body_count, shadow_lights))
	_light_image.set_pixel(AMBIENT_SLOT, 0, _ambient * dim)
	_light_image.set_pixel(AMBIENT_SLOT, 1, _moon * moon_dim)
	_light_texture.update(_light_image)

	for index: int in body_count:
		var body := bodies[index]
		_body_image.set_pixel(index, 0, Color(body.x, body.y, body.z, body.w))
	_body_texture.update(_body_image)

	for lamp: DreamLamp in _lamps:
		if lamp.glow != null:
			lamp.glow.modulate.a = lamp.power_at(_time) * dim if is_enabled else 0.0


## lit 是提燈還剩多少，gloom 是這個夢本來有多黑。
func darken(lit: float, gloom: float) -> void:
	dim = lit * (1.0 - gloom)
	moon_dim = lit * sqrt(1.0 - gloom)


func set_enabled(value: bool) -> void:
	is_enabled = value
	_ambient = NIGHT if value else Color(0.6, 0.6, 0.68)
	_moon = MOON if value else Color.BLACK


func _materials() -> Array[ShaderMaterial]:
	return [ground_material, sprite_material, fog_material]


## 畫面上看得到影響的燈，由近到遠。
func _nearest(view_center: Vector2) -> Array[DreamLamp]:
	var ranked: Array[Vector2] = []
	for index: int in _lamps.size():
		var lamp := _lamps[index]
		var offset := TdMap.to_screen(lamp.ground) - view_center
		if absf(offset.x) > 320.0 + lamp.radius * 1.4:
			continue
		if absf(offset.y) > 180.0 + lamp.radius * 0.8 + lamp.height:
			continue
		ranked.append(Vector2(Vector2(offset.x, offset.y * 1.6).length(), index))
	ranked.sort()
	var found: Array[DreamLamp] = []
	for item: Vector2 in ranked:
		found.append(_lamps[int(item.y)])
	return found
