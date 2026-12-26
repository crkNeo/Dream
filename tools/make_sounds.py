"""把 CC0 錄音剪開、變調、疊成遊戲的聲音，寫到 art/sound/ 和 data/sounds.tres。

用法：python tools/make_sounds.py            全部重做
      python tools/make_sounds.py hit crit   只重做這幾個（資料表照樣整份重寫）
要 numpy、scipy，還有 ffmpeg（環境變數 FFMPEG，或在 PATH 裡）。
來源在 tools/sounds/raw/，每個檔是誰錄的、授權在哪裡看，寫在 tools/sounds/ASSET_CREDITS.md。
"""

import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from scipy.signal import butter, resample, sosfiltfilt

ROOT = Path(__file__).resolve().parent.parent
RAW, OUT = ROOT / "tools/sounds/raw", ROOT / "art/sound"
TABLE = ROOT / "data/sounds.tres"
FFMPEG = os.environ.get("FFMPEG") or shutil.which("ffmpeg") or "C:/Program Files/FFMPEG/bin/ffmpeg.exe"
RATE = 44100
EAR = butter(1, 180, "highpass", fs=RATE, output="sos")
FLOOR = butter(2, 48, "highpass", fs=RATE, output="sos")


def lay(src, gain=0.0, *, at=0.0, cut=(0.0, 0.0), pitch=0.0, low=0, high=0, back=False, fade=0.0):
    """疊一層。gain 分貝；at 晚幾秒進來；cut 從哪秒剪到哪秒；pitch 半音；
    low、high 只留多少赫茲以下、以上；back 倒著放；fade 最後幾秒淡出。"""
    return dict(src=src, gain=gain, at=at, cut=cut, pitch=pitch, low=low, high=high, back=back, fade=fade)


def steps(kind):
    return [[lay(f"step_{kind}_{side}{i}", low=5000, fade=0.05)] for side in "lr" for i in (1, 2, 3)]


# 名稱 → (音量分貝, 隨機變調幾成, 最短間隔秒, [每一種版本疊哪幾層])
# 音量是最響那一段的響度，所有聲音先拉到一樣響再套用，所以可以直接互相比較。
ONCE = {
    # 揮打：布和風。第三下重揮多一層低的。
    "swing": (-15, 0.08, 0.05, [[lay("swing_a"), lay("cloth2", -8)], [lay("swing_f"), lay("cloth3", -8)],
        [lay("swing_b", cut=(0.02, 0.42)), lay("cloth2", -8, pitch=3)], [lay("swing_d"), lay("swing_a", -4, pitch=2)]]),
    "swing_big": (-11, 0.05, 0.05, [[lay("swing_big", pitch=-3), lay("swing_a", -5, pitch=-6), lay("cloth1", -8)],
        [lay("swing_big", pitch=-5), lay("swing_f", -4, pitch=-5), lay("cloth1", -8, pitch=-2)]]),
    # 打中：悶的一下加一點提燈玻璃，才不會只像打在布上。
    "hit": (-11, 0.07, 0.045, [[lay("thump1"), lay("hit_meat2", -5), lay("ui_glass_001", -13)],
        [lay("thump3"), lay("hit_wood", -7), lay("ui_glass_002", -13)], [lay("thump2"), lay("hit_meat1", -5)],
        [lay("thump1", pitch=2), lay("hit_stone", -8), lay("ui_glass_003", -14)]]),
    "crit": (-8, 0.04, 0.06, [[lay("thump3", pitch=-2), lay("hit_metal", -9), lay("glass3", -13), lay("boom_orch", -6, fade=0.3)],
        [lay("thump1", pitch=-3), lay("hit_metal", -9, pitch=-2), lay("glass1", -12), lay("boom_orch", -6, pitch=1, fade=0.3)]]),
    "vanish": (-15, 0.1, 0.07, [[lay("rpg_spell_01", low=3000), lay("air_hiss", -10, cut=(0, 0.7), high=1200, fade=0.5)],
        [lay("rpg_spell_01", low=2600, pitch=-3), lay("air_hiss", -10, cut=(0.6, 1.3), high=900, fade=0.5)]]),
    "dodge": (-14, 0.06, 0.1, [[lay("cloth1", cut=(0.05, 0.45)), lay("swing_c", -5, pitch=-4)], [lay("cloth3"), lay("swing_e", -5, pitch=-3)]]),
    "slip": (-12, 0.02, 0.2, [[lay("ui_glass_001", pitch=5), lay("cymbal_rev", -8, cut=(0.4, 0.83), high=2000), lay("bell_dark", -10, pitch=19, cut=(0.1, 1.5), fade=0.9)]]),
    "hurt": (-8, 0.05, 0.12, [[lay("bodyfall1", cut=(0.6, 0.95)), lay("hit_meat1", -5), lay("rpg_chain_01", -14, low=6000)],
        [lay("bodyfall2", cut=(0.46, 0.9)), lay("hit_meat2", -5), lay("rpg_chain_01", -14, pitch=-2, low=6000)]]),
    "guard": (-10, 0.05, 0.12, [[lay("flap1", high=60), lay("hit_wood", -4), lay("leather", -4)]]),
    "down": (-7, 0.0, 1.0, [[lay("bodyfall2", cut=(0.46, 1.1)), lay("boom_orch", -3, pitch=-3), lay("bell_dark", -9, at=0.35, pitch=-5, fade=1.5)]]),
    "step": (-29, 0.08, 0.1, steps("stone")), "step_soft": (-29, 0.08, 0.1, steps("sand")),
    # 怪。
    "claw": (-19, 0.12, 0.07, [[lay("swing_c")], [lay("swing_d", pitch=3)], [lay("swing_e", pitch=2)]]),
    "charge": (-16, 0.08, 0.12, [[lay("rpg_creature_misc_01", pitch=-7), lay("swing_big", -4)], [lay("rpg_creature_misc_03", pitch=-6), lay("swing_a", -3, pitch=-2)]]),
    "toss": (-19, 0.1, 0.08, [[lay("swing_c", pitch=-2), lay("leather", -7)], [lay("swing_e"), lay("leather", -7, pitch=2)]]),
    "land": (-15, 0.1, 0.08, [[lay("rpg_stones_01"), lay("thump2", -3)], [lay("hit_stone"), lay("thump1", -3)]]),
    "shield": (-15, 0.04, 0.2, [[lay("coldsnap", cut=(0, 0.5), fade=0.3), lay("ui_glass_002", -4, pitch=-5)]]),
    "crack": (-10, 0.06, 0.1, [[lay("glass1"), lay("ice1", -4, cut=(0.12, 0.7))], [lay("glass3"), lay("ice1", -4, pitch=-3, cut=(0.12, 0.7))]]),
    # 預告：低低的一聲吸氣，提醒有東西要來。畫面上的紅圈才是主要的提示。
    "warn": (-23, 0.05, 0.28, [[lay("cymbal_rev", cut=(0.2, 0.83), low=2400, pitch=-5), lay("rpg_spell_01", -7, pitch=-9, low=900)]]),
    # 每一招。
    "ticket_go": (-13, 0.06, 0.05, [[lay("card_slide4"), lay("flip3", -3)], [lay("card_slide3"), lay("flip3", -3, pitch=2)]]),
    "ticket_stick": (-18, 0.08, 0.05, [[lay("card_place2")], [lay("card_place4", cut=(0.24, 0.5))], [lay("card_place3")]]),
    "ticket_burn": (-9, 0.05, 0.08, [[lay("rip2"), lay("match", -4, cut=(0.05, 0.8), fade=0.4), lay("boom_orch", -3, pitch=3)],
        [lay("rip1", cut=(0.06, 0.6)), lay("match", -4, cut=(0.05, 0.8), pitch=-2, fade=0.4), lay("boom_orch", -3, pitch=5)]]),
    "bell_ring": (-9, 0.0, 0.08, [[lay("desk_bell", low=9000, fade=0.9), lay("bell_dark", -4, pitch=12, cut=(0.1, 2.2), fade=1.2), lay("thump1", -9)]]),
    "stamp_down": (-6, 0.03, 0.1, [[lay("book_close", pitch=-4), lay("slam3", -3, cut=(0.06, 0.6), fade=0.2), lay("boom_orch", -3, pitch=-2)]]),
    "bulb_go": (-13, 0.07, 0.05, [[lay("ui_glass_003", pitch=2), lay("swing_c", -4), lay("switch", -8, cut=(0.7, 0.95), high=500)]]),
    "bulb_hit": (-15, 0.1, 0.05, [[lay("glass3", pitch=3)], [lay("glass1", pitch=2)], [lay("rpg_item_gem_02"), lay("glass3", -5, pitch=5)]]),
    "shadow_open": (-9, 0.04, 0.12, [[lay("teleport", low=1800, fade=0.4), lay("rpg_creature_misc_03", -9, pitch=-10), lay("boom_orch", -4, pitch=-4)]]),
    "shadow_grab": (-17, 0.1, 0.07, [[lay("rpg_creature_misc_01", pitch=-9), lay("leather", -4)], [lay("rpg_creature_misc_03", pitch=-8), lay("leather", -4, pitch=-2)]]),
    "chase_hop": (-14, 0.05, 0.03, [[lay("swing_c", pitch=4), lay("rpg_spell_02", -6)], [lay("swing_e", pitch=5), lay("rpg_spell_02", -6, pitch=2)]]),
    "chase_end": (-7, 0.03, 0.15, [[lay("rpg_spell_01"), lay("glass2", -11, cut=(0.22, 0.9), fade=0.3), lay("boom_orch", 0)]]),
    "whisper": (-12, 0.04, 0.12, [[lay("whisper1", high=300, cut=(0, 1.1), fade=0.4)], [lay("whisper2", high=300, cut=(0, 1.1), fade=0.4)], [lay("whisper3", high=300, cut=(0, 1.1), fade=0.4)]]),
    "charm": (-12, 0.03, 0.12, [[lay("ui_confirmation_002", pitch=-3), lay("amb_chimes", -9, cut=(8.3, 9.7), pitch=4, fade=0.9)]]),
    "charm_end": (-17, 0.05, 0.12, [[lay("ui_glass_002", pitch=-4), lay("ice1", -7, cut=(0.12, 0.6))]]),
    "alarm_ring": (-11, 0.0, 0.08, [[lay("alarm", cut=(0.17, 0.62), low=8000, fade=0.2), lay("thump2", -5)]]),
    "bus_go": (-9, 0.03, 0.2, [[lay("car", cut=(1.0, 2.8), high=40, fade=0.8), lay("horn", -9, cut=(0, 0.35), low=3500, fade=0.1)]]),
    "bus_turn": (-14, 0.05, 0.2, [[lay("brake", cut=(0.05, 0.8), low=6000, fade=0.3)]]),
    "crash_down": (-7, 0.04, 0.12, [[lay("slam1", cut=(0.1, 0.6)), lay("glass1", -9), lay("boom_orch", 0, pitch=-3)]]),
    "draw_roll": (-14, 0.06, 0.1, [[lay("dice_shake", cut=(0.18, 0.75), fade=0.1)], [lay("dice_throw")]]),
    "blast": (-9, 0.06, 0.06, [[lay("glass2", -5, cut=(0.22, 0.9), fade=0.3), lay("boom_orch", 0, pitch=2)], [lay("glass1", -4), lay("boom_orch", 0, pitch=4)]]),
    "trigger": (-21, 0.05, 0.1, [[lay("ui_pluck_001", pitch=5)]]),
    "no": (-20, 0.0, 0.2, [[lay("ui_error_006", low=3000)]]),
    # 撿東西。越稀有越亮。
    "shard": (-16, 0.08, 0.04, [[lay("rpg_item_gem_02"), lay("ui_glass_001", -7, pitch=3)], [lay("rpg_item_gem_03"), lay("ui_glass_003", -7, pitch=2)]]),
    "loot": (-14, 0.05, 0.08, [[lay("rpg_item_misc_01"), lay("belt", -8)]]),
    "loot_good": (-11, 0.02, 0.1, [[lay("rpg_item_gem_01"), lay("ui_confirmation_001", -3), lay("amb_chimes", -8, cut=(4.0, 5.5), pitch=5, fade=1.0)]]),
    "legend": (-7, 0.0, 0.5, [[lay("bell_dark", pitch=7, cut=(0.1, 3.6), fade=2.0), lay("ui_confirmation_003", -5, at=0.12, pitch=-2),
        lay("amb_chimes", -5, at=0.1, cut=(8.3, 11.3), pitch=3, fade=1.8), lay("boom_orch", -4)]]),
    "drop_good": (-14, 0.03, 0.2, [[lay("amb_chimes", cut=(6.5, 7.6), pitch=7, fade=0.8), lay("coins2", -9)]]),
    # 門和隨機事件。
    "gate_open": (-9, 0.0, 0.4, [[lay("latch"), lay("creak2", -4, at=0.08), lay("bell_dark", -7, at=0.1, cut=(0.1, 2.6), pitch=5, fade=1.5)]]),
    "gate_in": (-10, 0.0, 0.5, [[lay("teleport", low=5000, fade=0.4), lay("cymbal_rev", -5, cut=(0, 0.83))]]),
    # 打電話的人耳邊聽到的「嘟」，和別人的電話鈴聲分開。
    "dial_tone": (-21, 0.0, 0.1, [[lay("tone:440:1.5"), lay("tone:480:1.5", -1)]]),
    # 心跳監視器：短的一聲是心跳，長的是停了。tone 是算出來的純音，不用錄音。
    "monitor_beat": (-22, 0.0, 0.1, [[lay("tone:960:0.13")]]),
    "monitor_flat": (-23, 0.0, 1.0, [[lay("tone:960:9.0")]]),
    "safe_tick": (-17, 0.03, 0.05, [[lay("rpg_lock_02")], [lay("ui_tick_001", pitch=-5), lay("metal_click", -6, cut=(0.05, 0.2))]]),
    "safe_wake": (-9, 0.0, 0.3, [[lay("alarm2", cut=(0.07, 0.95), low=6000, fade=0.4), lay("rpg_lock_01", -5), lay("boom_orch", -3, pitch=-5)]]),
    "safe_open": (-8, 0.0, 0.3, [[lay("rpg_lock_01"), lay("latch", -3, at=0.12), lay("creak1", -4, at=0.2, pitch=-5), lay("coins1", -8, at=0.45), lay("pot", -9, at=0.2, pitch=-6, low=1500)]]),
    "frozen_open": (-7, 0.0, 0.3, [[lay("ice1"), lay("glass2", -7, at=0.1, cut=(0.22, 1.3), fade=0.4), lay("coldsnap", -9, cut=(0, 0.9), fade=0.5), lay("boom_orch", -3)]]),
    "counter_deal": (-10, 0.0, 0.3, [[lay("desk_bell", low=9000, fade=1.2), lay("book_place", -4, at=0.3), lay("card_slide1", -7, at=0.42)]]),
    # 王。
    "king_step": (-16, 0.08, 0.1, [[lay("thump3", pitch=-7), lay("step_stone_l1", -11, pitch=-6)], [lay("thump1", pitch=-7), lay("step_stone_r2", -11, pitch=-6)]]),
    "king_slam": (-7, 0.05, 0.08, [[lay("slam3", cut=(0.06, 0.6), pitch=-3, fade=0.2), lay("boom_orch", 0, pitch=-4), lay("rpg_stones_01", -9)],
        [lay("slam2", pitch=-2, fade=0.3), lay("boom_orch", 0, pitch=-3), lay("hit_stone", -6, pitch=-4)]]),
    "king_sweep": (-11, 0.05, 0.08, [[lay("swing_big", pitch=-8), lay("swing_a", -3, pitch=-9), lay("cloth1", -9, pitch=-5)]]),
    "king_rush": (-10, 0.05, 0.1, [[lay("car", cut=(1.2, 2.2), pitch=-3, high=50, fade=0.5), lay("swing_big", -2, pitch=-6)]]),
    "king_field": (-9, 0.03, 0.2, [[lay("bell_dark", pitch=-7, cut=(0.1, 2.2), fade=1.2), lay("cymbal_rev", -8, back=True, cut=(0, 0.8), low=4000), lay("boom_orch", -3, pitch=-6)]]),
    "king_door": (-8, 0.05, 0.1, [[lay("slam1", cut=(0.1, 0.6)), lay("door_close", -8)], [lay("slam3", cut=(0.06, 0.6)), lay("creak3", -8)]]),
    "king_box": (-12, 0.07, 0.06, [[lay("hit_wood", pitch=-3), lay("leather", -4), lay("thump2", -2)], [lay("rpg_wood_01", pitch=-4), lay("thump1", -2)]]),
    "king_paper": (-13, 0.08, 0.06, [[lay("flip1", cut=(0.28, 0.7)), lay("thump2", -3)], [lay("book_close", pitch=3), lay("flip2", -5)]]),
    "king_whip": (-10, 0.05, 0.08, [[lay("chop", pitch=2), lay("flip3", -3), lay("swing_c", -3, pitch=-3)]]),
    "king_bell": (-9, 0.02, 0.1, [[lay("bell_dark", pitch=2, cut=(0.1, 2.6), fade=1.6), lay("amb_clock", -8, cut=(24.7, 25.1), pitch=-4)]]),
    "king_scissors": (-9, 0.04, 0.08, [[lay("scissors", pitch=-5), lay("latch", -7, pitch=-5), lay("swing_c", -5)]]),
    "king_leaves": (-13, 0.07, 0.08, [[lay("cloth1", pitch=4, high=600), lay("flip2", -3), lay("swing_e", -4)]]),
    "king_balls": (-11, 0.05, 0.08, [[lay("dice_throw", pitch=-5), lay("thump2", -2)], [lay("dice_shake", cut=(0.4, 0.95), pitch=-5, fade=0.1), lay("thump1", -2)]]),
    "king_topple": (-6, 0.03, 0.1, [[lay("slam1", cut=(0.1, 0.6), pitch=-3), lay("pot", -7, pitch=-9), lay("glass1", -10), lay("boom_orch", 0, pitch=-4)]]),
    "king_beam": (-11, 0.03, 0.1, [[lay("switch", cut=(0.7, 1.0), pitch=-4, high=200), lay("car", -1, cut=(1.2, 2.1), high=50, fade=0.4)]]),
    "king_brake": (-10, 0.04, 0.15, [[lay("brake", cut=(0.05, 1.2), pitch=-2, low=6000, fade=0.5), lay("thump3", -6, pitch=-4)]]),
    "king_ring": (-9, 0.0, 0.12, [[lay("phone", cut=(0.02, 1.1), low=6500, pitch=-3, fade=0.6), lay("thump2", -6)]]),
    "king_weak": (-10, 0.0, 0.4, [[lay("ui_confirmation_001", pitch=-5), lay("bell_dark", -5, cut=(0.1, 1.8), pitch=12, fade=1.2)]]),
    "king_rage": (-7, 0.0, 0.5, [[lay("rpg_creature_monster_01", pitch=-9), lay("rpg_creature_misc_03", -4, pitch=-12), lay("boom_orch", 0, pitch=-6), lay("cymbal_rev", -8, back=True, cut=(0, 0.8), low=5000)]]),
    "king_stop": (-9, 0.0, 0.5, [[lay("cymbal_rev", cut=(0, 0.83), low=5000), lay("bell_dark", -1, at=0.8, cut=(0.1, 4.5), pitch=-3, fade=2.4)]]),
    "king_down": (-6, 0.0, 0.5, [[lay("bodyfall2", cut=(0.46, 1.1), pitch=-4), lay("boom_orch", 0, pitch=-6), lay("air_hiss", -12, at=0.1, high=900, fade=1.4), lay("bell_dark", -7, at=0.2, pitch=-7, fade=2.0)]]),
    "lamp_down": (-12, 0.0, 0.5, [[lay("ui_glass_002", pitch=-7), lay("book_place", -6), lay("bell_dark", -8, at=0.1, cut=(0.1, 3.6), pitch=9, fade=2.4)]]),
    # 介面。紙、木頭、鎖，不用電子音。
    "ui_move": (-25, 0.04, 0.03, [[lay("card_place1", high=300)], [lay("card_place4", high=300, cut=(0.24, 0.5))]]),
    "ui_ok": (-18, 0.03, 0.05, [[lay("card_slide2"), lay("ui_click_003", -6)]]),
    "ui_back": (-20, 0.03, 0.05, [[lay("book_open"), lay("ui_back_002", -8)]]),
    "ui_page": (-18, 0.05, 0.08, [[lay("flip2")], [lay("flip3")]]),
    "ui_buy": (-13, 0.03, 0.08, [[lay("book_place"), lay("coins2", -5), lay("rpg_item_coins_01", -8)]]),
    "ui_learn": (-11, 0.02, 0.08, [[lay("ui_confirmation_002", pitch=-5), lay("match", -6, cut=(0.05, 0.6), fade=0.3), lay("ui_glass_001", -8, pitch=5)]]),
    "ui_equip": (-15, 0.05, 0.08, [[lay("belt"), lay("latch", -8), lay("cloth3", -5)]]),
    # 鋪子和結局。沿用原來的檔名，換成真的錄音。
    "bell": (-13, 0.02, 0.1, [[lay("desk_bell", low=9000, fade=1.2), lay("amb_chimes", -8, cut=(0.6, 2.2), fade=1.2)]]),
    "door": (-12, 0.02, 0.2, [[lay("teleport", low=4000, fade=0.4), lay("rip1", -6, cut=(0.06, 0.6), pitch=-7), lay("bell_dark", -8, cut=(0.1, 2.0), pitch=7, fade=1.4)]]),
    "stamp": (-11, 0.03, 0.08, [[lay("book_close", pitch=-2), lay("chop", -6, pitch=-4), lay("card_place2", -9)]]),
    "ring": (-10, 0.0, 0.2, [[lay("phone", cut=(0.02, 1.9), low=7000, fade=0.4)]]),
    "ring_far": (-18, 0.0, 0.2, [[lay("phone", cut=(0.02, 1.9), low=2200, fade=0.4)]]),
    "place": (-15, 0.05, 0.1, [[lay("book_place"), lay("hit_wood", -8, low=2500)]]),
    # 櫃台的燈，第一晚自己點亮的那一下。
    "lamp_on": (-10, 0.0, 0.1, [[lay("switch", cut=(0.7, 0.95)), lay("match", -5, at=0.05, cut=(0.05, 0.8), fade=0.5)]]),
    "point": (-8, 0.0, 0.5, [[lay("bell_dark", pitch=9, cut=(0.1, 3.0), fade=2.0), lay("ui_confirmation_003", -4, at=0.15, pitch=-3), lay("amb_chimes", -5, at=0.2, cut=(4.0, 6.4), pitch=3, fade=1.6), lay("match", -7, cut=(0.05, 0.8), fade=0.5)]]),
}

# 環境聲：接頭看不出來的一圈。名稱 → (音量, 幾秒, 要不要左右錯開, 層)。前面有 theme 的就是那張地圖的。
LOOPS = {
    "air_hospital": (-31, 20, True, [lay("amb_computer", high=70), lay("amb_hum", -5, high=60)]),
    "air_doors": (-31, 16, True, [lay("amb_hum", high=60, pitch=-3), lay("amb_night", -4, high=200)]),
    "air_notes": (-33, 19, False, [lay("amb_clock2", high=60, cut=(0.3, 23.9)), lay("amb_fridge", -7, high=110, cut=(0, 21.6))]),
    "air_office": (-30, 20, True, [lay("amb_computer", high=70, pitch=-2), lay("amb_fan", -6, high=60, low=1500)]),
    "air_bus": (-29, 15, True, [lay("bus_in", high=35, low=1800)]),
    "air_flower": (-31, 16, True, [lay("amb_crickets", low=6000, pitch=-3), lay("amb_night", -5, high=150)]),
    "air_lotto": (-31, 15, True, [lay("amb_fan", high=70, low=2500), lay("amb_computer", -7, high=200, pitch=5)]),
    "air_poles": (-28, 16, True, [lay("amb_wind", high=90, cut=(0.4, 18.8)), lay("amb_hum", -10, high=80, pitch=2)]),
    "air_road": (-30, 14, True, [lay("amb_crickets2", low=5000), lay("amb_wind", -3, high=90, cut=(0.4, 15.9))]),
    "air_home": (-31, 16, True, [lay("amb_city", high=70), lay("amb_wind", -9, high=120)]),
    "air_shop": (-33, 24, True, [lay("amb_rain", high=120, low=7000), lay("amb_rain2", -3, high=120, low=5000)]),
    # 開頭動畫的病房，窗外的雨。
    "air_rain": (-21, 20, True, [lay("amb_rain", high=120, low=7000), lay("amb_rain2", -3, high=120, low=5000)]),
    "heart": (-22, 1.5, False, [lay("heartbeat", low=400, cut=(0.0, 1.79))]),
}
# 音樂：名稱 → (音量, [接起來的檔], 從哪一秒開始重複, 半音)。
SONGS = {
    "song_shop": (-25, ["music_haunt"], 0.0, -2), "song_dream": (-25, ["music_cavern"], 0.0, 0),
    "song_dark": (-26, ["music_horror"], 0.0, 0), "song_king": (-19, ["music_battle_in", "music_battle"], 12.8, 0),
    "song_end": (-20, ["music_nostalgia"], 0.0, 0), "song_late": (-24, ["music_mys"], 0.0, 0),
}


def read(src: str, channels=1) -> np.ndarray:
    if src.startswith("tone:"):
        _kind, pitch, seconds = src.split(":")
        at = np.arange(int(float(seconds) * RATE)) / RATE
        tone = np.sin(at * 2 * np.pi * float(pitch)) + 0.12 * np.sin(at * 4 * np.pi * float(pitch))
        tone *= np.clip(np.minimum(at, at[-1] - at) / 0.006, 0, 1)
        return np.repeat(tone[:, None], channels, axis=1) * 0.5
    found = next(RAW.glob(f"{src}.*"), None)
    if found is None:
        sys.exit(f"找不到來源 {src}")
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", str(found), "-ac", str(channels), "-ar", str(RATE),
        "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, channels).astype(float)


def loud(x: np.ndarray) -> float:
    """最響的 60 毫秒有多響。低音打折算，因為耳朵和小喇叭都聽不太到，不然悶的聲音會整個不見。"""
    w = min(int(RATE * 0.06), len(x))
    heard = sosfiltfilt(EAR, np.vstack([x, np.zeros((400, x.shape[1]))]), axis=0)
    power = np.convolve((heard ** 2).mean(1), np.ones(w) / w, "valid")
    return float(np.sqrt(power.max())) + 1e-9


def shape(layer: dict) -> np.ndarray:
    x = read(layer["src"])
    start, end = (int(value * RATE) for value in layer["cut"])
    x = x[start:end or None]
    if layer["cut"] == (0.0, 0.0) and len(x) < RATE * 8:
        # 沒寫剪哪裡的，前面的空白自動去掉，按下去才不會慢半拍。
        heard = np.nonzero(np.abs(x[:, 0]) > np.abs(x).max() * 0.04)[0]
        x = x[max(heard[0] - 60, 0):heard[-1] + int(RATE * 0.05)]
    if layer["back"]:
        x = x[::-1]
    for kind, edge in (("low", layer["low"]), ("high", layer["high"])):
        if edge:
            x = sosfiltfilt(butter(2, edge, "lowpass" if kind == "low" else "highpass", fs=RATE, output="sos"), x, axis=0)
    if layer["pitch"]:
        x = resample(x, int(len(x) / 2 ** (layer["pitch"] / 12)))
    x = x.copy()
    ends = min(len(x), max(int(layer["fade"] * RATE), 200))
    x[-ends:] *= np.linspace(1, 0, ends)[:, None] ** 1.5
    x[:40] *= np.linspace(0, 1, 40)[:, None]
    return x / loud(x) * 10 ** (layer["gain"] / 20)


def mix(layers: list) -> np.ndarray:
    parts = [(int(layer["at"] * RATE), shape(layer)) for layer in layers]
    out = np.zeros((max(at + len(x) for at, x in parts), 1))
    for at, x in parts:
        out[at:at + len(x)] += x
    return settle(sosfiltfilt(FLOOR, out, axis=0) if len(out) > 100 else out)


def settle(x: np.ndarray) -> np.ndarray:
    """響度一致，超過的尖峰軟軟地壓下來。"""
    return np.tanh(x / loud(x) * 0.32 / 0.95) * 0.95


def circle(seconds: float, is_wide: bool, layers: list) -> np.ndarray:
    """頭尾交疊成一圈。左右各取一半圈的位置，聽起來才有寬度。"""
    size, seam = int(seconds * RATE), int(min(seconds * 0.12, 1.5) * RATE)
    out = np.zeros((size, 1))
    for layer in layers:
        x = shape({**layer, "fade": 0.0})
        if len(x) < size + seam:
            sys.exit(f"{layer['src']} 只有 {len(x) / RATE:.1f} 秒，不夠繞 {seconds} 秒")
        # 等功率交疊：兩段不相干的聲音疊起來，音量才不會凹下去。
        turn = np.linspace(0, np.pi / 2, seam)[:, None]
        x, tail = x[:size].copy(), x[size:size + seam]
        x[:seam] = x[:seam] * np.sin(turn) + tail * np.cos(turn)
        out += x
    out = settle(out)
    return np.hstack([out, np.roll(out, size // 2)]) if is_wide else out


def write(name: str, x: np.ndarray, quality: int) -> None:
    subprocess.run([FFMPEG, "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(x.shape[1]),
        "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
        str(OUT / f"{name}.ogg")], input=np.clip(x, -1, 1).astype(np.float32).tobytes(), check=True)


def song(files: list, pitch: float) -> np.ndarray:
    x = np.vstack([read(name, 2) for name in files])
    x = sosfiltfilt(butter(2, 35, "highpass", fs=RATE, output="sos"), x, axis=0)
    if pitch:
        x = resample(x, int(len(x) / 2 ** (pitch / 12)))
    return np.tanh(x / np.sqrt((x ** 2).mean()) * 0.1) * 0.95


def main() -> None:
    wanted = set(sys.argv[1:])
    jobs = []
    for name, (_gain, _wobble, _gap, takes) in ONCE.items():
        for index, layers in enumerate(takes):
            jobs.append((name, lambda n=f"{name}_{index + 1}", a=layers: write(n, mix(a), 5)))
    for name, (_gain, seconds, is_wide, layers) in LOOPS.items():
        jobs.append((name, lambda n=name, a=(seconds, is_wide, layers): write(n, circle(*a), 3)))
    for name, (_gain, files, _loop, pitch) in SONGS.items():
        jobs.append((name, lambda n=name, a=(files, pitch): write(n, song(*a), 4)))
    with ThreadPoolExecutor(6) as pool:
        list(pool.map(lambda job: job[1](), [job for job in jobs if not wanted or job[0] in wanted]))

    def listed(rows: dict) -> str:
        return "{\n" + ",\n".join(f'&"{key}": {value}' for key, value in rows.items()) + "\n}"

    once = {name: f"Vector4({gain}, {wobble}, {gap}, {len(takes)})" for name, (gain, wobble, gap, takes) in ONCE.items()}
    long = {name: f"Vector2({row[0]}, 0)" for name, row in LOOPS.items()}
    long |= {name: f"Vector2({gain}, {loop})" for name, (gain, _files, loop, _pitch) in SONGS.items()}
    TABLE.write_text(
        '[gd_resource type="Resource" script_class="SoundTable" format=3]\n\n'
        '[ext_resource type="Script" path="res://scripts/core/sound_table.gd" id="1_table"]\n\n'
        '[resource]\nscript = ExtResource("1_table")\n'
        f"once = Dictionary[StringName, Vector4]({listed(once)})\n"
        f"loops = Dictionary[StringName, Vector2]({listed(long)})\n", encoding="utf-8", newline="\n")
    print(f"{len(jobs)} 個檔，{len(ONCE)} 種聲音、{len(LOOPS)} 個環境、{len(SONGS)} 首")


if __name__ == "__main__":
    main()
