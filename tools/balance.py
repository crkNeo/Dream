"""錢和強化夠不夠用：每晚賺多少、升到幾級、打王要多久。

用法：python tools/balance.py
價錢和報酬直接讀遊戲的檔案；下面三個假設要自己更新。
錢的來源沒有隨機，所以直接算，不用跑隨機模擬。等裝備掉落做好再加。
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# 假設一：機器人打第一晚的王，三招都用約 81 秒，完全不放技能約 108 秒（見交接日誌）。
WITH_SKILLS, SWINGS_ONLY = 81.0, 108.0
# 假設二：GDD「委託單與難度」，單子每階敵人體力乘 1.35，這裡當成一晚升一階。
HEALTH_STEP = 1.35
# 假設三：10 晚，每晚 1 張主線，所有的夢都選清除。
NIGHTS = 10

# 對王的傷害裡，揮打佔多少。其餘由三招平分。
SWING_SHARE = WITH_SKILLS / SWINGS_ONLY
SHARES = [SWING_SHARE] + [(1 - SWING_SHARE) / 3] * 3


def number(path: str, name: str) -> float:
    text = (ROOT / path).read_text(encoding="utf-8")
    return float(re.search(rf"\b{name} (?::=|=) ([\d.]+)", text).group(1))


MAX_LEVEL = int(number("data/upgrades.tres", "max_level"))
STEP = number("data/upgrades.tres", "power_step")
SWING = number("data/upgrades.tres", "swing_step")
FIRST = number("data/upgrades.tres", "first_cost")
MORE = number("data/upgrades.tres", "cost_step")
MAIN = number("scripts/story/story.gd", "MAIN_PAY")
RANDOM = number("scripts/story/story.gd", "RANDOM_PAY")


def cost(level: int) -> float:
    return FIRST + MORE * (level - 1)


def spend(money: float, levels: list[int], swing_first: bool) -> float:
    """平均升，或先把揮打升滿。回傳剩多少錢。"""
    while True:
        open_ones = [i for i in range(4) if levels[i] < MAX_LEVEL]
        if not open_ones:
            return money
        pick = 0 if swing_first and 0 in open_ones else min(open_ones, key=lambda i: levels[i])
        if money < cost(levels[pick]):
            return money
        money -= cost(levels[pick])
        levels[pick] += 1


def power(levels: list[int]) -> float:
    steps = [SWING] + [STEP] * (len(SHARES) - 1)
    return sum(share * (1 + step * (level - 1)) for share, step, level in zip(SHARES, steps, levels))


def main() -> None:
    full = sum(cost(level) for level in range(1, MAX_LEVEL))
    print(f"一招升滿 {full:.0f} 元，四招 {full * 4:.0f} 元，等於 {full * 4 / RANDOM:.0f} 張散客單")
    print(f"對王的傷害，揮打約佔 {SWING_SHARE:.0%}\n")
    for title, jobs, swing_first in [
        ("只做主線，平均升", 0, False),
        ("每晚加 2 張散客，平均升", 2, False),
        ("每晚加 2 張散客，先升揮打", 2, True),
        ("每晚加 6 張散客，平均升", 6, False),
    ]:
        print(f"{title}\n  晚  揮打/當票/鈴/印章  剩錢  威力  打王秒數  還缺幾倍")
        money, levels = 0.0, [1] * 4
        for night in range(1, NIGHTS + 1):
            now = power(levels)
            lack = HEALTH_STEP ** (night - 1) / now
            print(f"  {night:2}  {'/'.join(map(str, levels)):>17} {money:5.0f}"
                  f"  {now:.2f}  {WITH_SKILLS * lack:7.0f}  {lack:7.1f}")
            money = spend(money + MAIN + RANDOM * jobs, levels, swing_first)
        print()


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
