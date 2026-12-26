class_name ComicSheet
extends Node2D
## 一層畫面。畫什麼由外面決定。
## 不能寫成 ComicPanel 的內部類別：有內部類別的變數時，繼承它的類別會載不進來。

var paint := Callable()


func _draw() -> void:
	if paint.is_valid():
		paint.call(self)
