# 夢境鋪子

Godot 4.7.2 專案。斜俯視動作刷寶。目前可以玩完第一晚：Ines 的委託，從她進門到天亮。「被追卻跑不動」有正式美術，其他四個夢還是佔位圖。

## 開始

1. 在 Godot 的專案管理員按「匯入」，選這個資料夾的 `project.godot`。
2. 按 F5 執行。

也可以不開編輯器：雙擊 `play_story.bat` 玩故事（有存檔會先問要繼續還是從第一晚開始），雙擊 `play_topdown.bat` 只測試跑圖和打王。

鋪子裡：WASD 走動，F 查看、說話、確定（手把是左搖桿和 B），Esc 或 Back 取消，沒開東西時是調音量；在夢裡是暫停，也能調音量。每次有進展就自動存檔；在夢裡打到一半關掉，會回到入夢之前。

存檔在 `%APPDATA%\Godot\app_userdata\夢境鋪子\save.json`。`.bak` 是上一次的，檔名有 `.old` 的是重新開始前的進度，有 `.broken` 的是讀不出來的。

| 按鍵 | 手把 | 動作 |
| --- | --- | --- |
| WASD 或方向鍵 | 左搖桿 | 移動 |
| 空白鍵 | A | 閃避 |
| 滑鼠左鍵（可按住） | X | 揮打，自動轉向滑鼠那一側的敵人 |
| 滑鼠右鍵 | Y | 當票飛擲 |
| Q | RB | 按櫃台鈴 |
| Tab | 十字鍵上 | 只有測試場景：輪流換 Q 的技能。委託中的三招在鋪子的架子上裝 |
| E | RT | 蓋章重壓 |
| | 右搖桿 | 瞄準，不推就自動瞄附近的敵人 |
| R | | 換一張地圖；在王的場地是重打 |
| B | | 直接去打王（目前只有「被追卻跑不動」有） |
| 1 到 5 | | 換成另一個夢 |
| F2、F3、F4、F5 | | 開關震動、命中停頓、光影、減少閃光 |

## 調手感

打開 `data/player_tuning.tres`，在右邊的屬性檢視器改數字：移動、閃避、每一段揮打的時間與範圍都在這裡。

## 調技能、加技能

每招一個檔案，在 `data/skills/`：倍率、冷卻、顆數、距離、恐慌層數都在裡面。有第二下的招，Delay 是隔多久，After Power 是第二下的倍率。兩招之間的間隔在 `data/player_tuning.tres` 的 Skill Gap。

改造台每級多痛（揮打另外算）、每級多貴，在 `data/upgrades.tres`。改完跑 `python tools/balance.py`，看十晚下來錢夠不夠、打王要多久。

天賦樹在 `tools/make_talents.py` 改名稱、數值和位置，改完跑一次，它會寫出 `data/talents.tres`。

輔助寶石的數值在 `data/supports/`，一顆一個檔。`on_` 開頭的五顆是觸發輔助，威力、冷卻和條件的數字在 `scripts/core/damage.gd` 的 `TRIGGER_` 開頭。

裝備的詞綴、範圍和掉落機率在 `tools/make_gear.py` 改，改完跑一次，它會寫出 `data/gear.tres`。圖示和換裝的主角圖用 `tools/bake/gear.py` 產生。

每個夢的規則（幾秒被追上、幾秒暗下來、幾秒忘一招）在 `data/dreams/<夢>/theme.tres` 的「規則」。

委託單每階的難度、詞綴和報酬在 `data/jobs.tres`。

新增一招：在 `scripts/skills/` 寫一個繼承 `Skill` 的指令碼，建立對應的 `SkillData` 檔，再放進主角的 Loadout。不用改戰鬥程式。

## 調王

打開 `data/bosses/` 裡的檔案：體力、每招的傷害、範圍、預告時間、破綻都在裡面。

## 改劇情和對話

所有台詞都在 `scripts/story/story_lines.gd`，每段不超過 80 字（自動檢查會數）。委託單的內容在 `scripts/story/commission.gd`，三選一的說明在 `scripts/shop/choice_view.gd`。

## 加一張新立繪

原圖放進 `art/portraits/source/`，執行 `tools/bake/portraits.py`，會產生去背、閉眼、當票雕版三張。閉眼版要先在程式裡填眼睛的位置。

## 做夢境地圖

一個夢由許多「地塊」拼成。打開 `data/dreams/` 裡任一個夢的地塊檔，在屬性檢視器的 Layout 用文字畫：

| 字 | 意思 |
| --- | --- |
| `.` | 地面 |
| `,` | 鋪石小徑 |
| `=` | 橋面 |
| `_` | 空的，夢的邊界 |
| `#` | 房子或高牆，會擋視線 |
| `t`、`l`、`c` | 樹、路燈、矮障礙 |
| `e`、`s` | 一群敵人、碎屑 |
| `b` | 長椅。會繞兩圈的地圖，從主路的長椅裡挑一張放沒剪過的票 |
| `S`、`X`、`G` | 起點、離開的門、守門的敵人 |

- 每一行要一樣長。
- 邊上連續 4 格以上的 `.` 就是開口。主路的地塊至少要有 3 個開口，岔路盡頭至少 1 個。
- 哪一區接哪一區、用什麼顏色，寫在同資料夾的 `theme.tres`。`a-b` 是直接相接，`a~b` 是中間用橋。燈和窗戶的顏色也在那裡。
- 遊戲裡用哪張地圖，看委託單的 `place`，也就是資料夾名稱。主線寫在 `scripts/story/commission.gd` 的 `MAINS`，名字寫在 `PLACES`。
- 現在有正式美術的是 `chased`（深夜街區）、`hospital`（Ines）、`doors`（Paul）、`notes`（Theo）、`office`（Grace）、`bus`（Walt），其他四張是佔位圖。用 `play_topdown.bat` 按 1～9 切換（`bus` 是第 10 張，要在故事裡看）。

## 自動檢查

雙擊 `run_tests.bat`，或在編輯器打開 `tests/test_runner.tscn` 按 F6。結果與截圖會存到 `tests/output/`。

雙擊 `record_story.bat` 會自動演一遍第一晚，存成 `tests/output/story.avi`。

雙擊 `record_film.bat` 會自動玩 26 秒並錄成 `tests/output/film.avi`。

雙擊 `record_skills.bat` 會把三招基礎技能近看錄一遍（含慢動作），存成 `tests/output/show.avi`。要錄別組就在後面加名字：`record_skills.bat support`（輔助）、`gear`（裝備）、`fear`、`whisper`、`boss`。

## 重做美術圖

圖由 `tools/bake/` 的程式產生：`models.py` 是房子、樹和物件，`ground.py` 是地面，`hospital.py`、`doors.py`、`notes.py` 是 Ines、Paul、Theo 的地圖，`hero.py` 是主角，`figure.py` 是怪物，`skills.py` 是燈泡、當票、鈴、印章和技能圖示，`boss.py` 是王。`ines.py` 是 Ines，`paul.py` 是 Paul，`shop.py` 是鋪子，`portraits.py` 處理立繪，`sound.py` 是音效。C 的部分第一次執行會自動編譯，需要 gcc 和 Python 的 numpy、pillow、opencv-python、cairocffi。怎麼執行見[交接日誌](docs/交接日誌.md)的「美術工具」。

特效的連續圖：`tools/make_flipbooks.py`（來源在 `tools/fx/`，TsubuNova 做的，MIT 授權），路燈和號碼球是 `tools/bake/crash.py`、`ball.py`。開頭漫畫的圖：原圖在 `art/story/source/`，改完執行 `tools/cut_opening.py` 重新拆層，六張過場是 `tools/cut_scenes.py`。介面的帳本、徽章、外框原圖在 `art/ui/source/`，執行 `tools/cut_ui.py`。聲音：改 `tools/make_sounds.py` 的配方再執行一次，要裝 ffmpeg。

## 資料夾

- `scenes/`：場景
- `scripts/core/`：傷害公式、手感、按鍵、測試房
- `scripts/actors/`：主角與敵人
- `scripts/topdown/`：斜俯視的地圖、主角、敵人
- `scripts/skills/`：技能
- `scripts/story/`：劇情進度、委託、台詞
- `scripts/shop/`：鋪子、對話、當票、三選一、結算
- `scripts/bosses/`：王的數值格式
- `scripts/dream/`：夢境地圖的產生、場景佈置、光影
- `shaders/`：光影著色器
- `art/`：每個夢的圖集，由烘焙程式產生
- `art/portraits/`：立繪；`art/shop/`：鋪子；`art/sound/`：音效和音樂，來源都是 CC0（`tools/sounds/ASSET_CREDITS.md`），由 `tools/make_sounds.py` 剪好；`art/fx/`：特效的連續圖
- `data/dreams/`：每個夢的地塊與連接方式
- `addons/edgar.godot/`：開源的配置核心（MIT）
- `scripts/ui/`：畫面資訊
- `data/`：可調的數值
- `docs/`：企劃與進度

## 版本紀錄

這個資料夾就是 GitHub 專案。每次收工用 GitHub Desktop 按「Commit」再按「Push origin」，雲端就有一份備份。

不會放進 Git 的：`.godot/`（Godot 自己產生的快取）、`tests/output/`（截圖和錄影）、`_to_delete/`。

## 文件

- [CLAUDE.md](CLAUDE.md)：給 Claude Code 的說明
- [交接日誌](docs/交接日誌.md)：做到哪、下一步、還沒定案的事
- [GDD](docs/GDD.md)：實作規格
- [設計文件](docs/設計文件.md)：故事與規則的由來
- [任務進度表](docs/任務進度表.md)：81 項任務與里程碑
- [任務追蹤日誌](docs/任務追蹤日誌.md)：每天做了什麼、花多久、卡在哪

以這個資料夾的文件為準。每次收工：先更新任務進度表的狀態，再到日誌補一筆。
