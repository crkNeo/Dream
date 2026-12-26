class_name DreamTheme
extends Resource
## 一個夢的地圖設定：有哪些地塊、怎麼連、什麼顏色。

@export var title := ""
@export var chunks: Array[DreamChunk] = []
## 每一區的名字與用途，寫法是「名字:用途」。
@export var areas := PackedStringArray()
## 哪兩區相連。「名字-名字」直接相接，「名字~名字」中間用一座橋。
@export var links := PackedStringArray()
## 另外幾種地形，每一種是一組不同的相連方式；要換區的話，把「名字:用途」也寫進來。
@export var forms: Array[PackedStringArray] = []
## 只用這幾個種子，路才會往畫面深處走。空的就什麼都可以。
@export var seeds := PackedInt32Array()
## 沒有相連的區至少隔幾格。
@export_range(0, 6) var spacing := 0

## 只有這張地圖才有的怪。圖是 art/figures/名稱.tres，打法是 scripts/topdown/mob_名稱.gd。空的就沒有。
@export var mob := &""

@export_group("規則")
## 畫面左上角寫給玩家看的那一句。
@export var rule := ""
## 有人照主角走過的路跟來，慢這麼多秒。0 是沒有這條規則。
@export var chase_delay := 0.0
## 被追上扣多少睡意。
@export var chase_harm := 12.0
## 手電筒幾秒從最亮到最暗，0 是不會暗。
@export var dims_in := 0.0
## 每隔幾秒忘掉一招，0 是沒有這條規則。
@export var forget_every := 0.0
## 忘掉多久才想起來。
@export var forget_time := 5.0
## 每隔幾秒，主角頭上的燈會亮。站在光裡不能放技能。0 是沒有這條規則。
@export var light_every := 0.0
## 先閃這麼久才亮。
@export var light_warn := 1.0
## 亮多久。
@export var light_time := 5.0
## 光圈半徑，單位是格。
@export var light_reach := 2.5
## 第一次走進門會回到起點，要找出不一樣的那張長椅。
@export var loops := false
## 離起點越遠的房子用越後面的款式，不隨機挑。
@export var wears_out := false
## 每隔幾秒，前面的路上長出一叢花。站在花裡走得慢，揮打會把花打散。0 是沒有這條規則。
@export var grows_every := 0.0
## 每隔幾秒，先看到自己倒下的影子，然後東西才掉下來。
@export var foretells_every := 0.0
## 每隔幾秒，腳下的板子會掉。掉下去就回到幾秒前站的地方。
@export var drops_every := 0.0
## 每隔幾秒，遠處的車燈忽然就到了面前。
@export var headlights_every := 0.0
## 四周有多黑，自己的燈不受影響。0 是不變，1 是全黑。
@export_range(0.0, 1.0) var gloom := 0.0

@export_group("王")
@export var arena: DreamChunk
@export var boss: BossData
## 王的樣子，空的就是只剩鞋子的大衣。
@export var boss_sheet: FigureSheet

@export_group("")
## 有圖集就用正式場景與光影，沒有就畫成灰模。
@export var atlas: DreamAtlas

@export_group("顏色")
@export var ground := Color(0.17, 0.16, 0.25)
@export var ground_alt := Color(0.19, 0.18, 0.28)
@export var edge_left := Color(0.1, 0.09, 0.17)
@export var edge_right := Color(0.075, 0.07, 0.13)
@export var building := Color(0.27, 0.25, 0.38)
@export var plant := Color(0.17, 0.26, 0.27)
@export var low := Color(0.36, 0.27, 0.36)
@export var light := Color(1.0, 0.81, 0.45)
@export var sky := Color(0.055, 0.05, 0.09)
## 路燈和窗戶的光。
@export var street := Color(1.0, 0.56, 0.21)
@export var window := Color(1.0, 0.52, 0.19)
## 地面邊緣往下延伸多深。
@export var edge_depth := 26.0


func chunks_for(role: String) -> Array[DreamChunk]:
	var found: Array[DreamChunk] = []
	for chunk: DreamChunk in chunks:
		if chunk.role == role:
			found.append(chunk)
	return found
