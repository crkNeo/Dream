class_name TdStepEffects
extends RefCounted
## 王的特效：鞋印、聲波、踩裂的地面、門裡衝出來的殘影。

const DEEP := Color(0.42, 0.05, 0.12)
const MID := Color(0.95, 0.34, 0.3)
const HOT := Color(1.0, 0.88, 0.78)

var fx: TdEffects

var _boss: TdBoss
var _ghost: ShaderMaterial


func _init(effects: TdEffects) -> void:
	fx = effects


func watch(boss: TdBoss, ghost_material: ShaderMaterial) -> void:
	_boss = boss
	_ghost = ghost_material
	_ghost.set_shader_parameter("vanish", 1.0)
	boss.stepped.connect(_on_step)
	boss.hazard_burst.connect(_on_hazard)
	boss.hazard_placed.connect(_on_placed)
	boss.move_changed.connect(_on_move)
	boss.defeated.connect(func() -> void: _on_defeated(boss))


## 每走一步：一個鞋印，一圈聲波。
func _on_step(at: Vector2, heading: Vector2, is_left: bool) -> void:
	_print_shoe(at, heading, is_left)
	var is_running := _boss.is_rushing()
	var wave := _wave(at, 62.0 if is_running else 40.0, 0.5)
	wave.dim(0.5 if is_running else 0.28)
	if is_running:
		fx.dust(at, 6)
		Feel.shake(2.5)
		fx.ghost(_boss, _ghost_copy(), Color(0.9, 0.2, 0.24, 1.3))


func _on_placed(hazard: TdHazard, during: TdBoss.Move) -> void:
	if during != TdBoss.Move.CROWD:
		return
	var foot := TdPhantom.new()
	foot.sheet = _boss.sheet
	foot.heading = hazard.aim
	foot.windup = hazard.windup
	foot.material = _ghost_copy()
	foot.position = fx.spot_of(hazard.ground)
	fx.place(foot)


func _on_hazard(hazard: TdHazard, during: TdBoss.Move) -> void:
	match hazard.shape:
		TdHazard.Shape.CIRCLE:
			_slam(hazard, during)
		TdHazard.Shape.SECTOR:
			var wave := fx.burst(
				hazard.ground, hazard.reach * 1.1, 0.4, hazard.aim.angle(), hazard.half_angle
			)
			wave.paint(DEEP, MID, HOT)
			_cut(hazard, 0.5)
			_cut(hazard, -0.5)
			Feel.shake(5.0)
		_:
			Feel.shake(3.0)
			if during == TdBoss.Move.DOORS:
				_rush_past(hazard)


## 所有的門一起衝出人來：沿著紅線留下一排殘影。
func _rush_past(hazard: TdHazard) -> void:
	var facing := FigureSheet.direction_of(hazard.aim)
	for index: int in 4:
		var at := hazard.ground + hazard.aim * hazard.reach * (index + 0.5) / 4.0
		var shade := TdGhost.new()
		shade.tint = Color(0.9, 0.2, 0.24, 1.3)
		shade.texture = _boss.sheet.color
		shade.centered = false
		shade.region_enabled = true
		shade.region_rect = _boss.sheet.region("run", index, facing)
		shade.offset = -_boss.sheet.origin
		shade.position = fx.spot_of(at)
		shade.material = _ghost_copy()
		fx.place(shade)
		fx.dust(at, 6)


## 踩下去：裂痕、衝擊波、碎石。
func _slam(hazard: TdHazard, during: TdBoss.Move) -> void:
	if during == TdBoss.Move.THROW:
		# 箱子落地只有灰塵，不會把地面砸裂。
		_wave(hazard.ground, hazard.reach * 1.4, 0.35)
		fx.dust(hazard.ground, 16)
		Feel.shake(3.0)
		return
	var is_heavy := during == TdBoss.Move.STOMP
	var crack := TdMark.new()
	crack.is_crack = true
	crack.reach = hazard.reach
	crack.life = 3.4 if is_heavy else 1.8
	crack.position = fx.spot_of(hazard.ground)
	fx.place(crack)
	_wave(hazard.ground, hazard.reach * (2.3 if is_heavy else 1.5), 0.5)
	fx.dust(hazard.ground, 34 if is_heavy else 12)
	var power := 2.2 if is_heavy else 0.9
	fx.lights.flash(hazard.ground, Color(1.0, 0.5, 0.36), 200.0, power, 0.2)
	Feel.shake(7.0 if is_heavy else 3.5)


func _on_move(next: TdBoss.Move) -> void:
	if next != TdBoss.Move.TRIP:
		return
	var at := _boss.ground + _boss.aim * 46.0
	var wave := fx.burst(at, 120.0, 0.7)
	wave.paint(Color(0.6, 0.25, 0.04), Color(1.0, 0.68, 0.24), Color(1.0, 0.95, 0.75))
	fx.dust(at, 30)
	Feel.shake(6.0)


func _on_defeated(boss: TdBoss) -> void:
	_wave(boss.ground, 260.0, 1.1)
	var column := fx.pillar(boss.ground, 44.0, 170.0, 1.1)
	if column != null:
		column.paint(Color(0.1, 0.0, 0.05), Color(0.5, 0.05, 0.14), MID, HOT)
	for index: int in 3:
		fx.vanish(boss.ground, boss.radius * 1.6, 110.0)
	fx.lights.flash(boss.ground, Color(1.0, 0.6, 0.4), 380.0, 3.4, 0.7)
	Feel.shake(10.0)


func _print_shoe(at: Vector2, heading: Vector2, is_left: bool) -> void:
	var mark := TdMark.new()
	mark.heading = heading
	mark.is_left = is_left
	mark.position = fx.spot_of(at)
	fx.place(mark)


func _wave(at: Vector2, reach: float, seconds: float) -> TdBurst:
	var wave := fx.burst(at, reach, seconds)
	wave.paint(DEEP, MID, HOT)
	return wave


func _cut(hazard: TdHazard, turn: float) -> void:
	var cut := TdCut.new()
	cut.position = fx.spot_of(hazard.ground + hazard.aim.rotated(turn) * hazard.reach * 0.55)
	cut.heading = TdMap.to_screen(hazard.aim.rotated(turn))
	cut.tint = Color(0.95, 0.2, 0.26)
	cut.length = 64.0
	cut.thick = 15.0
	fx.place(cut)


func _ghost_copy() -> ShaderMaterial:
	return _ghost.duplicate() as ShaderMaterial
