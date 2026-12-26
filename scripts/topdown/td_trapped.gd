class_name TdTrapped
extends TdFind
## 凍住的夢：裡面有一隻特別強的。放出來打倒牠，那份感覺這一場就是你的。

enum Stage { ICE, CRACK, LOOSE, DONE }

const CRACK_TIME := 0.6
## 這些地圖自己的怪適合單獨變強，其他的要成群或成對才有意思。
const SOLO: Array[StringName] = [&"signal", &"gurney", &"parcel", &"rider", &"eyes"]
const FORESIGHT_EVERY := 4.0
const BRIEFS: Dictionary[StringName, String] = {
	&"fear": "打得比較痛", &"desire": "有兩個影子跟著牠", &"repeat": "手腳比較快",
	&"omen": "每隔幾秒閃過一下", &"wake": "身上有一層護盾",
}

var stage := Stage.ICE
var boon: RunBoon
var elite: TdEnemy

## 跟著那隻走的光，混在一群裡也認得出是牠。
var _glow: TdAura
var _time := 0.0
var _dodge_left := 0.0
var _inside: Sprite2D
## 怪後面那一叢晶柱。
var _back: Sprite2D


func look() -> StringName:
	return &"amber"


func _pick() -> void:
	var frozen := TdFinds.RULES.frozen
	boon = frozen[dice.randi() % frozen.size()]
	tint = boon.tint


func _make_aura() -> TdAura:
	return TdAura.create(tint, 78.0, 190.0)


func _stock() -> void:
	# 介面的顏色偏粉，晶體要濃一點，才不會和地上的光混在一起。
	var low := minf(tint.r, minf(tint.g, tint.b)) * 0.7
	var gem := (Vector3(tint.r, tint.g, tint.b) - Vector3.ONE * low) / (1.0 - low)
	set_effect_color(&"gem", gem)
	var pages := load("res://art/figures/amber_back.tres") as FigureSheet
	_back = Sprite2D.new()
	_back.texture = pages.color
	_back.material = room.lights.figure_material(pages, room.theme.atlas != null)
	(_back.material as ShaderMaterial).set_shader_parameter(&"gem", gem * 0.75)
	_back.centered = false
	_back.region_enabled = true
	_back.offset = figure.offset
	add_child(_back)
	move_child(_back, figure.get_index())
	_show_inside()


## 隔著結晶看得到裡面那隻，停在要打人的那一刻。
func _show_inside() -> void:
	var pages := TdPacks.sheet_of(_kind(), room.theme.mob)
	_inside = Sprite2D.new()
	_inside.texture = pages.color
	_inside.centered = false
	_inside.region_enabled = true
	_inside.region_rect = pages.region("windup", pages.count("windup") - 1, 1)
	_inside.offset = -pages.origin
	_inside.material = room.lights.figure_material(pages, room.theme.atlas != null)
	(_inside.material as ShaderMaterial).set_shader_parameter("edge_light", Vector3.ONE * 0.8)
	add_child(_inside)
	move_child(_inside, figure.get_index())


## 炸完剩下的碎石算地上的東西，不能蓋住攻擊預告。
func _lay_low(layer: int) -> void:
	figure.z_index = layer
	_back.z_index = layer


func _kind() -> TdEnemy.Kind:
	return TdEnemy.Kind.LOCAL if room.theme.mob in SOLO else TdEnemy.Kind.BEAST


func lamp() -> DreamLamp:
	return DreamLamp.create(ground + Vector2(16, 16), 40.0, 170.0, tint, 3.4)


func is_waiting() -> bool:
	return stage == Stage.ICE


func title() -> String:
	return "凍住的夢　" + boon.title


func brief() -> String:
	return "裡面那隻很強，%s\n打倒後，這一場：%s" % [BRIEFS[boon.id], "　".join(boon.gains())]


func use() -> void:
	stage = Stage.CRACK
	Sounds.play(&"crack")
	_time = 0.0
	Feel.shake(4.0)
	room.effects.flare(ground, Vector2.ZERO, 60.0, tint, true, 46.0)


## 前後兩叢永遠是同一格。
func show_frame(new_action: String, progress: float) -> void:
	super.show_frame(new_action, progress)
	if _back != null:
		_back.region_rect = figure.region_rect


func advance(delta: float) -> void:
	super.advance(delta)
	_time += delta
	match stage:
		Stage.ICE:
			loop_frame("idle")
		Stage.CRACK:
			show_frame("crack", minf(_time / CRACK_TIME, 1.0))
			if _time >= CRACK_TIME:
				_let_out()
		Stage.LOOSE:
			loop_frame("rest")
			_watch(delta)
		Stage.DONE:
			loop_frame("rest")


func _let_out() -> void:
	stage = Stage.LOOSE
	Sounds.play(&"frozen_open")
	_inside.visible = false
	_lay_low(-2)
	map.block(TdMap.cell_of(ground), false)
	room.effects.burst(ground, 150.0, 0.7).wear(colors()).shape(TdBurst.Style.SHARD)
	room.effects.book(ground, TdFlipbook.Kind.FROST, 300.0, 1.1, tint)
	room.effects.book(ground, TdFlipbook.Kind.GLASS, 210.0, 0.7, tint, 40.0)
	room.effects.spray(ground, TdSpray.Kind.GLASS, 44, colors())
	room.effects.spray(ground, TdSpray.Kind.STAR, 18, colors())
	var rules := TdFinds.RULES
	elite = room.finds.wake(ground, _kind())
	elite.toughness *= rules.elite_life
	elite.damage *= rules.elite_harm * (1.25 if boon.id == &"fear" else 1.0)
	match boon.id:
		&"desire":
			for index: int in 2:
				room.finds.wake(spot_around(40.0, 70.0), TdEnemy.Kind.SHADE)
		&"repeat":
			elite.move_speed *= 1.25
			elite.windup_time *= 0.85
			elite.recover_time *= 0.7
	elite.health = elite.max_health
	if boon.id == &"wake":
		elite.give_shield(elite.max_health * 0.3)
	elite.defeated.connect(_on_beaten)
	_glow = TdAura.create(tint, elite.radius * 2.8, elite.tall + 60.0)
	_glow.bit_size = 3.5
	elite.add_child(_glow)
	elite.move_child(_glow, 0)
	room.lights.flash(ground, tint, 190.0, 3.0, 0.5)
	Feel.shake(6.0)


func _watch(delta: float) -> void:
	if not is_instance_valid(elite) or not elite.is_inside_tree():
		# 「終點就是起點」把牠收回去了，又凍在原地。
		stage = Stage.ICE
		_inside.visible = true
		_lay_low(0)
		aura.wanted = 1.0
		map.block(TdMap.cell_of(ground), true)
		return
	elite.set_effect_color(&"outline_light", Vector3(tint.r, tint.g, tint.b) * 0.9)
	_dodge_left -= delta
	if boon.id == &"omen" and _dodge_left <= 0.0:
		_dodge_left = FORESIGHT_EVERY
		elite.has_foresight = true


func _on_beaten() -> void:
	stage = Stage.DONE
	Sounds.play(&"loot_good")
	_glow.wanted = 0.0
	room.effects.spray(elite.ground, TdSpray.Kind.GLASS, 30, colors())
	room.finds.gain(boon)
