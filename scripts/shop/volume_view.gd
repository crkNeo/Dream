class_name VolumeView
extends ShopView
## 鋪子裡按取消鍵：調音量。

var _rows := VolumeRows.new()


func _process(delta: float) -> void:
	super._process(delta)
	if visible and InputSetup.using_pad:
		_rows.push(Input.get_vector("move_left", "move_right", "move_up", "move_down"))


func handle(event: InputEvent) -> bool:
	if ShopView.is_cancel(event):
		close(0)
		return true
	return _rows.handle(event)


func _draw() -> void:
	_dusk(0.62)
	_rise()
	draw_rect(Rect2(184, 156, 280, 60), Color(0, 0, 0, 0.4))
	_rows.draw(self, Rect2(180, 150, 280, 50))
	# 名字寫在一張紙上，釘在牌子的上緣，和夢裡的暫停一樣。
	HudArt.panel(self, &"page", Rect2(270, 122, 100, 32))
	HudArt.center(self, Rect2(270, 144, 100, 32), "聲音", 18, HudArt.PRINT)
	_foot("", "上下換一行　左右調　按 %s 關上" % cancel_name())
