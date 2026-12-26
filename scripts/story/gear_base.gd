class_name GearBase
extends Resource
## 一種底材：燈芯、別針、戒指……。傳奇也是一種底材，只是不能改。由 tools/make_gear.py 產生。

## 存檔用，定了就不要改。
@export var id := &""
@export var title := ""
## 裝在哪裡，對應 Gear.PLACES。
@export var place := &""
## 圖示是第幾格。
@export var icon := 0
## 本身就有的數值。
@export var stats: Dictionary[StringName, float] = {}
@export var brief := ""
@export var is_legend := false
## 主線的傳奇有兩種：打倒是撿到的，放下燈是客人送的。同一對只能有一件。
@export var pair := &""
@export var is_gift := false
## 穿上會變成什麼樣子。只有傳奇會換裝。
@export var sheet: FigureSheet
