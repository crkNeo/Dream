class_name ShardView
extends ShopView
## 歸還散客的夢，自己選要哪一種碎屑。打散拿得多，歸還拿得準。

const USES: Array[String] = ["重洗全部詞綴", "加一條詞綴", "重刷一條", "拿掉一條"]

var count := 0
var index := 0


func _init() -> void:
	super()
	_add_under(_draw_under)


## 回傳第幾種，-1 是先不要。
func ask(how_many: int) -> int:
	count = how_many
	index = 0
	open()
	return await closed


func handle(event: InputEvent) -> bool:
	if clock < 0.35:
		return true
	var motion := ShopView.hover_of(event)
	var mouse := event as InputEventMouseButton
	if motion != null:
		index = _at(motion.position) if _at(motion.position) >= 0 else index
	elif ShopView.is_cancel(event):
		close(-1)
	elif ShopView.is_confirm(event):
		if mouse == null:
			close(index)
		elif not mouse.double_click and _at(mouse.position) >= 0:
			close(_at(mouse.position))
	else:
		index = clampi(index + ShopView.step_of(event), 0, Gear.SHARDS.size() - 1)
	return true


func _box(card: int) -> Rect2:
	return Rect2(44.0 + card * 140.0, 142, 132, 112)


func _at(point: Vector2) -> int:
	for card: int in Gear.SHARDS.size():
		if _box(card).has_point(point):
			return card
	return -1


## 他把碎屑倒在托盤上讓你挑。
func _draw_under(on: Control) -> void:
	_dusk(0.99, Vector2(320, 190), on)
	_rise(on)
	WoodFrame.draw(on, Rect2(20, 82, 600, 198), false)


func _draw() -> void:
	_rise()
	var ask_words := "他說要謝謝你。%d 個碎屑，要哪一種？" % count
	var note := Rect2(320.0 - HudArt.width_of(ask_words, 16) * 0.5 - 18.0, 102, 0, 30)
	note.size.x = HudArt.width_of(ask_words, 16) + 36.0
	HudArt.panel(self, &"page", note)
	write_center(Rect2(0, 122, 640, 20), ask_words, 16, HudArt.PRINT, serif())
	for card: int in Gear.SHARDS.size():
		var kind := Gear.SHARDS[card]
		var box := _box(card)
		var tint := Gear.SHARD_TINTS[kind]
		var is_here := card == index
		HudArt.button(self, box, is_here, 1.0 if is_here else 0.8)
		var shade_of := tint if is_here else tint * HudArt.SHADED
		var middle := box.position + Vector2(roundf(box.size.x * 0.5), 0)
		var lift := roundf(sin(clock * 2.4) * 1.5) if is_here else 0.0
		_shine(middle + Vector2(0, 28), 34.0, 1.0 if is_here else 0.4)
		HudArt.put(self, &"shard_big", middle + Vector2(-13, 12.0 + lift), shade_of)
		var line := Rect2(box.position + Vector2(0, 62), box.size)
		write_center(line, Gear.SHARD_NAMES[kind], 16, shade_of, serif())
		line.position.y += 19.0
		write_center(line, USES[card], 11, HudArt.TEXT)
		line.position.y += 18.0
		write_center(line, "手上 %d 個" % Story.bits.get(kind, 0), 10, HudArt.DIM)
	draw_set_transform(Vector2.ZERO)
	_foot("", "%s　選擇　　%s　決定　　%s　先不要" % [sides_name(), confirm_name(), cancel_name()])
