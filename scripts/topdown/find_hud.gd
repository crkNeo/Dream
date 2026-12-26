class_name FindHud
extends Control
## 隨機事件的畫面：走近時的提示、櫃台上的兩樣東西、剛拿到什麼、這一場有哪些強化。

const CARD := Vector2(236, 62)
## 提示貼著技能列上緣，才不會擋住主角和眼前那樣東西。
const FOOT := 300.0
const NEWS_TIME := 4.0
const NEWS_TOP := 6.0
## 左上的票根和右上的小地圖中間。
const NEWS_MIDDLE := 312.0
const ROW_AT := Vector2(482, 0)

var _bead := Vector2(17, 17)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var room := (get_parent() as TdHud).room
	if room == null or room.is_building or room.director != null or room.finds == null:
		return
	if room.story != null and room.story.is_deciding():
		return
	_draw_boons(room.finds)
	var find := room.finds.near()
	if find != null:
		_draw_offer(find)
	elif room.finds.met_age < NEWS_TIME:
		var about: Array = TdPacks.LOCALS[room.theme.mob]
		_draw_news(about[0] as String, about[1] as String, HudArt.GOLD, room.finds.met_age)
	elif room.finds.newest != null and room.finds.newest_age < NEWS_TIME:
		var boon := room.finds.newest
		var words := "　".join(boon.gains() + boon.pawned())
		_draw_news(boon.title, words, boon.tint, room.finds.newest_age)


## 這一場的強化排成一列小珠子，名字在暫停裡看。
func _draw_boons(finds: TdFinds) -> void:
	for index: int in finds.boons.size():
		var at := boon_box(index).position
		HudArt.put(self, &"socket", at)
		draw_circle(at + _bead * 0.5, 4.0, finds.boons[index].tint)
		draw_circle(at + _bead * 0.5 - Vector2(1, 1), 1.5, Color.WHITE)


## 排在右上角的數量下面。
func boon_box(index: int) -> Rect2:
	var top := (get_parent() as TdHud).counts_bottom()
	return Rect2(Vector2(ROW_AT.x + index * 19.0, top), _bead)


func _draw_offer(find: TdFind) -> void:
	var key := "B" if InputSetup.using_pad else "F"
	var refusal := find.refusal()
	var counter := find as TdCounter
	if counter != null and refusal == "":
		_draw_deals(counter, key)
		return
	var lines := (refusal if refusal != "" else find.brief()).split("\n")
	var wide := HudArt.width_of(find.title(), 14) + 70.0
	for line: String in lines:
		wide = maxf(wide, HudArt.width_of(line))
	var tall := 22.0 + lines.size() * 16.0
	var box := Rect2(roundf(310.0 - wide * 0.5), FOOT - tall, wide + 20.0, tall)
	draw_rect(box, Color(HudArt.INK, 0.86))
	HudArt.frame(self, box)
	var tint := find.tint.lerp(Color.WHITE, 0.3)
	HudArt.say(self, box.position + Vector2(10, 16), find.title(), tint, 14)
	if refusal == "":
		var words := "%s　打開" % key if find is TdSafe else "%s　放出來" % key
		HudArt.hint(self, Vector2(box.end.x - 36.0, box.position.y + 16.0), words, HudArt.GOLD)
	for index: int in lines.size():
		HudArt.say(self, box.position + Vector2(10, 32 + index * 16), lines[index], HudArt.TEXT)


## 兩樣並排，站的那一邊亮起來。
func _draw_deals(counter: TdCounter, key: String) -> void:
	var picked := counter.side()
	for index: int in 2:
		var box := Rect2(Vector2(80.0 + index * (CARD.x + 8.0), FOOT - 79.0), CARD)
		var deal := counter.offers[index]
		HudArt.panel(self, &"page", box, Color.WHITE if index == picked else HudArt.SHADED)
		if index == picked:
			HudArt.picked(self, box)
		var at := box.position + Vector2(12, 17)
		HudArt.print_on(self, at, deal.title, 14)
		for line: String in deal.gains():
			at.y += 13.0
			HudArt.print_on(self, at, line, 10, HudArt.PRINT_BLUE)
		at.y += 13.0
		HudArt.print_on(self, at, "當掉：" + "、".join(deal.pawned()), 10, HudArt.PRINT_RED)
	var foot := Rect2(80, FOOT - 15.0, CARD.x * 2.0 + 8.0, 15)
	draw_rect(foot, Color(HudArt.INK, 0.8))
	HudArt.hint(self, foot.position + Vector2(foot.size.x * 0.5, 11), "站到哪一邊就是選哪一樣，按 %s 拿走" % key)


## 最上緣跳出來的一條：大字是名字，小字說明。貼著邊，才不會蓋到怪和紅色預告。
func _draw_news(title: String, words: String, tint: Color, age: float) -> void:
	var fade := minf(NEWS_TIME - age, 1.0)
	var wide := maxf(HudArt.width_of(words), HudArt.width_of(title, 16)) + 24.0
	var box := Rect2(roundf(NEWS_MIDDLE - wide * 0.5), NEWS_TOP, wide, 38)
	draw_rect(box, Color(HudArt.INK, 0.6 * fade))
	draw_rect(Rect2(box.position, Vector2(wide, 1)), Color(tint, fade))
	var row := Rect2(box.position + Vector2(0, 17), box.size)
	HudArt.center(self, row, title, 16, Color(tint, fade))
	row.position.y += 16.0
	HudArt.center(self, row, words, 12, Color(HudArt.TEXT, fade))
