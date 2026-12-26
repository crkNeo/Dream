class_name TdPacks
extends RefCounted
## 地圖上一群一群的怪：每一群有哪些、站在哪裡。同一張地圖每次都一樣。

const SHEETS: Dictionary[TdEnemy.Kind, FigureSheet] = {
	TdEnemy.Kind.SHADE: preload("res://art/figures/shade.tres"),
	TdEnemy.Kind.BEAST: preload("res://art/figures/beast.tres"),
	TdEnemy.Kind.GUARD: preload("res://art/figures/guard.tres"),
	TdEnemy.Kind.THROWER: preload("res://art/figures/thrower.tres"),
	TdEnemy.Kind.KEEPER: preload("res://art/figures/keeper.tres"),
}
## 地圖專屬的怪：名字，和第一次遇到時給的一句提示。
## 不能標成 PackedStringArray：常數裡存的還是一般的 Array，照著讀會全是空的。
const LOCALS: Dictionary[StringName, Array] = {
	&"signal": ["紅燈", "圈亮起來就站著別動，或走出圈外"],
	&"gurney": ["空輪床", "撞牆會彈一次，等它歪著停下再打"],
	&"parcel": ["沒人收的包裹", "蓋子闔上時很硬，打開了再打"],
	&"slips": ["便條紙群", "貼到身上會走得慢，揮打把紙打掉"],
	&"copier": ["影印機", "它會多印一份別的怪，先打掉機器"],
	&"rider": ["站著的乘客", "你看著它就不動；打了它會生氣"],
	&"bud": ["花苞", "站在兩道花瓣中間"],
	&"ball": ["開獎球", "數到 0 會炸，揮打可以打回去"],
	&"bird": ["電線鳥", "兩隻中間有電，熄掉的時候再穿過去"],
	&"eyes": ["路邊的眼睛", "被燈照到會愣住，接著直衝過來"],
}
## 後面每一群有這張地圖自己的怪的機率。第二群一定有，才看得到這張地圖特別在哪裡。
const LOCAL_RATE := 0.7
## 一次來好幾隻的。鳥要成對才拉得起電線，便條要好幾張才貼得滿。
const LOCAL_COUNT: Dictionary[StringName, int] = {&"bird": 2, &"slips": 3}

var _room: TdRoom
var _cells: Array[Vector2i] = []
var _seed := 0


func _init(host: TdRoom, cells: Array[Vector2i], map_seed: int) -> void:
	_room = host
	_seed = map_seed
	_cells = cells


## 每一群怪。同一張地圖每次都站在一樣的地方。
func spawn() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 1
	var order := _by_distance()
	for cell: Vector2i in _cells:
		var pack := _pick_pack(rng, cell == order[0])
		if _room.theme.mob != &"" and cell != order[0]:
			if rng.randf() < LOCAL_RATE or cell == order[1]:
				pack[0] = TdEnemy.Kind.LOCAL
				for index: int in LOCAL_COUNT.get(_room.theme.mob, 1) - 1:
					pack.append(TdEnemy.Kind.LOCAL)
		var crowd := _room.job.total(&"crowd")
		if crowd > 0.0:
			for index: int in floori(pack.size() * crowd + rng.randf()):
				pack.append(TdEnemy.Kind.SHADE)
		for kind: TdEnemy.Kind in pack:
			_room.spawn_enemy(_spot_near(rng, cell), kind)


## 在標記附近找一個站得下的位置。
func _spot_near(rng: RandomNumberGenerator, cell: Vector2i) -> Vector2:
	var center := TdMap.cell_center(cell)
	for index: int in 12:
		var at := center + Vector2(rng.randf_range(-70, 70), rng.randf_range(-70, 70))
		if _room.map.fits(at, 13.0) and _room.map.has_line(center, at):
			return at
	return center


## 每一群的位置，離起點近的排前面。
func _by_distance() -> Array[Vector2i]:
	_room.map.update_distance(TdMap.cell_center(_room.map.start_cell))
	var order := _cells.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _room.map.distance_at(a) < _room.map.distance_at(b))
	return order


## 一群 3 到 4 隻。第一群只有靠近的，後面才混進別種，每群至少留一隻靠近的。
func _pick_pack(rng: RandomNumberGenerator, is_first: bool) -> Array[TdEnemy.Kind]:
	var pack: Array[TdEnemy.Kind] = []
	for index: int in rng.randi_range(3, 4):
		pack.append(TdEnemy.Kind.SHADE)
	if is_first:
		return pack
	if rng.randf() < 0.5:
		pack[0] = TdEnemy.Kind.BEAST
	if rng.randf() < 0.6:
		pack[1] = TdEnemy.Kind.THROWER
	if pack.size() > 3 and rng.randf() < 0.75:
		pack[2] = TdEnemy.Kind.KEEPER
	return pack


## 這張地圖自己的怪，圖用到才載入，不會把每張地圖的都放進記憶體。
static func sheet_of(kind: TdEnemy.Kind, local: StringName) -> FigureSheet:
	if kind == TdEnemy.Kind.LOCAL:
		return load("res://art/figures/%s.tres" % local) as FigureSheet
	return SHEETS[kind]


static func make(kind: TdEnemy.Kind, local: StringName = &"") -> TdEnemy:
	match kind:
		TdEnemy.Kind.LOCAL:
			return (load("res://scripts/topdown/mob_%s.gd" % local) as GDScript).new() as TdEnemy
		TdEnemy.Kind.THROWER:
			var thrower := TdThrower.new()
			thrower.make_thrower()
			return thrower
		TdEnemy.Kind.KEEPER:
			var keeper := TdKeeper.new()
			keeper.make_keeper()
			return keeper
	var enemy := TdEnemy.new()
	enemy.max_health = 60.0
	if kind == TdEnemy.Kind.GUARD:
		enemy.make_guard()
	elif kind == TdEnemy.Kind.BEAST:
		enemy.make_beast()
	return enemy
