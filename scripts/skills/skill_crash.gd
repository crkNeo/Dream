class_name SkillCrash
extends Skill
## 路燈砸落：抱著一盞路燈跳過去，連人帶燈砸在地上。在空中打不到。

## 跳起來多高，單位是畫面像素。
const HIGH := 74.0

var _from := Vector2.ZERO
var _spot := Vector2.ZERO
var _lamp: TdCrash


func begin() -> void:
	super.begin()
	_from = owner.ground
	_spot = _landing()
	released = true
	owner.protect(data.startup + 0.15)
	_lamp = TdCrash.new()
	_lamp.time = data.startup
	_lamp.place_at(_spot, owner.map)
	owner.get_parent().add_child(_lamp)
	owner.tape.strike()
	owner.skill_released.emit(self)


## 站得下的地方才跳過去。
func _landing() -> Vector2:
	var offset := (_wanted_spot() - owner.ground).limit_length(data.reach * TdMap.TILE)
	if owner.map == null:
		return owner.ground + offset
	for part: int in range(10, 0, -1):
		var found := owner.ground + offset * part * 0.1
		if owner.map.fits(found, owner.wall_radius()) and owner.map.has_sight(owner.ground, found):
			return found
	return owner.ground


func tick(delta: float) -> bool:
	var now := owner.state_time
	var part := clampf(now / data.startup, 0.0, 1.0)
	if now - delta < data.startup:
		owner.place(_from.lerp(_spot, smoothstep(0.0, 1.0, part)))
		_raise(HIGH * sin(part * PI) if part < 1.0 else 0.0)
	if now >= data.startup and now - delta < data.startup:
		_land()
	return now >= length()


func can_cancel() -> bool:
	return owner.state_time > data.startup


func abort() -> void:
	_raise(0.0)
	if is_instance_valid(_lamp) and not _lamp.has_landed:
		_lamp.queue_free()


func _raise(high: float) -> void:
	if owner.figure != null:
		owner.figure.position.y = -roundf(high)


func _land() -> void:
	owner.stamp_landed.emit(_spot, reach())
	if is_instance_valid(_lamp):
		_lamp.land()
	for foe: TdActor in _foes_around(_spot):
		var push := (foe.ground - _spot).normalized()
		var hit := make_hit()
		hit.staggers = true
		owner.deal(foe, hit, push if push != Vector2.ZERO else owner.aim, hitstop(0.09), 7.0)
