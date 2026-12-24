class_name SkillData
extends Resource
## 一招技能的數值。新增技能時建立一個這種檔案，並指定行為指令碼。

enum Style { MELEE, SPELL, RANGED }
enum Element { FEAR, DESIRE, REPEAT, OMEN, WAKE }

@export var title := ""
@export_multiline var summary := ""
@export var style := Style.MELEE
@export var element := Element.FEAR
## 這招怎麼動，要繼承 Skill。
@export var behavior: GDScript
## 技能列上的圖示，由左到右第幾個。
@export var icon := 0

@export_group("數值")
## 技能倍率，1.0 就是 100%。持續傷害是每秒。
@export var power := 1.0
@export var cooldown := 4.0
@export_range(0.0, 1.0, 0.01) var crit_base := 0.07
## 每次命中疊幾層恐慌。
@export var panic := 0
## 第一個目標累積多少著迷。
@export var charm := 0.0
## 每多跳一個目標，著迷再加多少。
@export var charm_step := 0.0
## 幾顆、幾刀、幾次。
@export var count := 1
## 單位是格。
@export var reach := 5.0
## 單位是格。
@export var radius := 2.0
@export var duration := 0.0
@export var knockback := 0.0

@export_group("動作")
## 主角動作圖的名稱。
@export var action := "throw"
## 按下到放出來。手感要求是不超過 0.1 秒。
@export_range(0.0, 0.5, 0.01) var startup := 0.08
@export_range(0.0, 1.0, 0.01) var recovery := 0.2
