class_name SoundTable
extends Resource
## 每個聲音多大聲。由 tools/make_sounds.py 產生，要改就改那裡。

## 名稱 → 音量分貝、隨機變調幾成、最短間隔幾秒、有幾種版本。
@export var once: Dictionary[StringName, Vector4] = {}
## 環境聲和音樂：名稱 → 音量分貝、播完從第幾秒接著重複。
@export var loops: Dictionary[StringName, Vector2] = {}
