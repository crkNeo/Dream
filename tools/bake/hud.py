"""夢裡和鋪子的介面圖：提燈、技能托盤、票根、紙、木板、牌子、按鍵、罐子、小圖示。執行：python3 hud.py

全部拼成一張 art/ui/hud.png，位置同時寫進 data/hud_art.tres，程式照名字拿。
"""
import math
import os
import random

import numpy as np
from PIL import Image

from skills import cairo, poly

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..')
K = 12
INK = (.075, .05, .105)
WOOD, WOOD2, WOOD3 = (.30, .17, .13), (.20, .11, .10), (.42, .25, .16)
BRASS, BRASS2, BRASS3 = (.80, .57, .25), (.46, .28, .13), (1, .87, .55)
PAPER, PAPER2, PAPER3 = (.87, .79, .62), (.70, .59, .44), (.95, .89, .74)
RED = (.70, .16, .17)


def sheet(w, h):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, w * K, h * K)
    c = cairo.Context(surface); c.scale(K, K)
    c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    return surface, c


def done(surface, soft=False):
    """縮成像素。邊緣不留半透明，疊在場景上才跟其他像素圖一樣利。"""
    w, h = surface.get_width(), surface.get_height()
    a = np.frombuffer(bytes(surface.get_data()), np.uint8).reshape(h, w, 4)[..., [2, 1, 0, 3]].astype(float)
    a = a.reshape(h // K, K, w // K, K, 4).mean((1, 3))
    alpha = a[..., 3:] / 255
    rgb = np.where(alpha > 0, a[..., :3] / np.maximum(alpha, 1e-6), 0)
    if not soft:
        alpha = (alpha > .5).astype(float)
    return Image.fromarray(np.dstack([rgb.clip(0, 255), alpha * 255]).round().astype(np.uint8))


def fill(c, color, alpha=1.0, keep=False):
    c.set_source_rgba(*color, alpha)
    c.fill_preserve() if keep else c.fill()


def rect(c, x, y, w, h, color, alpha=1.0):
    c.rectangle(x, y, w, h); fill(c, color, alpha)


def stroke(c, wide, color, alpha=1.0, keep=False):
    c.set_line_width(wide); c.set_source_rgba(*color, alpha)
    c.stroke_preserve() if keep else c.stroke()


def ramp(c, y0, y1, *stops):
    g = cairo.LinearGradient(0, y0, 0, y1)
    for i, color in enumerate(stops):
        g.add_color_stop_rgb(i / (len(stops) - 1), *color)
    c.set_source(g)


# ---- 提燈：睡意 ----
LW, LH = 52, 78


def glass(c, grow=0.0):
    """玻璃的輪廓：下胖上窄。"""
    g = grow
    c.move_to(17 - g, 19 - g)
    c.curve_to(4 - g, 28, 4 - g, 55, 16 - g, 61 + g)
    c.line_to(36 + g, 61 + g)
    c.curve_to(48 + g, 55, 48 + g, 28, 35 + g, 19 - g)
    c.close_path()


def lantern_back():
    s, c = sheet(LW, LH)
    glass(c, 1.6); fill(c, INK)
    glass(c); ramp(c, 19, 61, (.10, .08, .14), (.15, .12, .20)); c.fill()
    return done(s)


def lantern_night():
    """滿的時候是一整片夜空。越往下越深，亮的那條水面由程式畫。"""
    s, c = sheet(LW, LH); rnd = random.Random(5)
    glass(c); c.clip(); ramp(c, 19, 61, (.62, .60, 1.0), (.40, .38, .90), (.24, .20, .62), (.17, .12, .42)); c.paint()
    for x, y, r in ((14, 60, 9), (26, 63, 10), (39, 60, 9)):
        c.arc(x, y, r, 0, 7); fill(c, (.44, .36, .82), .45)
    for _ in range(26):
        x, y = rnd.randint(8, 43), rnd.randint(21, 58)
        rect(c, x, y, 1, 1, (.90, .90, 1), rnd.choice((.45, .7, 1)))
    return done(s)


def lantern_dawn():
    """快醒的時候，退掉的那一段透出天亮的顏色。"""
    s, c = sheet(LW, LH)
    glass(c); c.clip(); ramp(c, 19, 61, (1, .90, .66), (1, .66, .42), (.86, .36, .36), (.45, .20, .36)); c.paint()
    return done(s)


def lantern_front():
    s, c = sheet(LW, LH)
    # 玻璃反光
    c.move_to(11, 28); c.curve_to(7.5, 36, 7.5, 44, 10.5, 51); stroke(c, 2, (1, 1, 1), .85)
    c.move_to(41.5, 47); c.curve_to(43, 43, 43, 39, 42.4, 36); stroke(c, 1.1, (1, 1, 1), .6)
    # 兩邊的鐵絲
    for m in (0, 1):
        c.save()
        if m:
            c.translate(LW, 0); c.scale(-1, 1)
        for wide, col in ((3.6, INK), (1.6, BRASS)):
            c.move_to(15, 14); c.curve_to(-2, 22, -2, 58, 11, 67); stroke(c, wide, col)
        c.restore()
    # 提把：捲捲的電話線
    for wide, col in ((4.2, INK), (2.0, (.62, .20, .22))):
        c.move_to(26, 8); c.curve_to(17, 8, 17, 1.8, 26, 1.8); c.curve_to(35, 1.8, 35, 8, 26, 8); stroke(c, wide, col)
    # 蓋子
    for x, y, w, h, top in ((20, 7, 12, 5, 0), (15, 11, 22, 8, 1)):
        rect(c, x - 1, y - 1, w + 2, h + 2, INK)
        g = cairo.LinearGradient(x, 0, x + w, 0)
        for t, col in ((0, BRASS2), (.3, BRASS3), (.55, BRASS), (1, BRASS2)):
            g.add_color_stop_rgb(t, *col)
        c.set_source(g); c.rectangle(x, y, w, h); c.fill()
        rect(c, x, y + h - 1, w, 1, BRASS2)
    for x in (18, 23, 28, 33):
        rect(c, x, 14, 1, 3, INK)
    # 底座，中間是放數字的牌子
    for x, y, w, h in ((11, 61, 30, 4), (6, 64, 40, 13)):
        rect(c, x - 1, y - 1, w + 2, h + 2, INK)
        g = cairo.LinearGradient(x, 0, x + w, 0)
        for t, col in ((0, BRASS2), (.25, BRASS3), (.5, BRASS), (1, BRASS2)):
            g.add_color_stop_rgb(t, *col)
        c.set_source(g); c.rectangle(x, y, w, h); c.fill()
    rect(c, 9, 65, 34, 11, INK); rect(c, 10, 66, 32, 9, (.16, .10, .15))
    return done(s)


def moon():
    s, c = sheet(9, 9)
    c.arc(4.5, 4.5, 4.4, 0, 7); fill(c, (.98, .95, .82)); c.arc(6.6, 3.4, 3.4, 0, 7); fill(c, (.80, .78, .92))
    return done(s)


# ---- 技能托盤 ----
def tray(w, side):
    """櫃台上的托盤。side：-1 左端、0 中段（可以重複鋪）、1 右端。"""
    s, c = sheet(w, 40)
    rect(c, 0, 0, w, 40, INK)
    ramp(c, 1, 39, WOOD3, WOOD, WOOD2); c.rectangle(0, 2, w, 36); c.fill()
    for y, a in ((9, .5), (16, .35), (25, .5), (32, .35)):
        rect(c, 0, y, w, 1, WOOD2, a)
    rect(c, 0, 1, w, 1, BRASS3); rect(c, 0, 2, w, 1, BRASS); rect(c, 0, 37, w, 1, BRASS); rect(c, 0, 38, w, 1, BRASS2)
    if side:
        c.save()
        if side > 0:
            c.translate(w, 0); c.scale(-1, 1)
        c.set_operator(cairo.OPERATOR_CLEAR); poly(c, [(0, 0), (4, 0), (0, 4)], INK); poly(c, [(0, 40), (4, 40), (0, 36)], INK)
        c.set_operator(cairo.OPERATOR_OVER)
        poly(c, [(0, 4), (4, 0), (12, 0), (9, 5), (5, 9), (5, 31), (9, 35), (12, 40), (4, 40), (0, 36)], INK)
        poly(c, [(1, 5), (5, 1), (10, 1), (7.4, 4.6), (4, 8.4), (4, 31.6), (7.4, 35.4), (10, 39), (5, 39), (1, 35)], BRASS)
        poly(c, [(1, 5), (5, 1), (10, 1), (9, 2.4), (5.6, 2.8), (2.4, 6), (2.4, 34), (1, 35)], BRASS3)
        for y in (7, 33):
            c.arc(5.2, y, 1.5, 0, 7); fill(c, INK); c.arc(5.0, y - .2, .8, 0, 7); fill(c, BRASS3)
        c.restore()
    return done(s)


def slot(size, color=BRASS, light=BRASS3, dark=BRASS2):
    """中間挖空的框，圖示放裡面。"""
    s, c = sheet(size, size); e = size
    rect(c, 0, 0, e, e, INK); rect(c, 1, 1, e - 2, e - 2, color)
    rect(c, 1, 1, e - 2, 1, light); rect(c, 1, 1, 1, e - 2, light); rect(c, 1, e - 2, e - 2, 1, dark); rect(c, e - 2, 1, 1, e - 2, dark)
    rect(c, 2, 2, e - 4, e - 4, INK)
    for x in (1, e - 3):
        for y in (1, e - 3):
            rect(c, x, y, 2, 2, light)
    c.set_operator(cairo.OPERATOR_CLEAR); c.rectangle(3, 3, e - 6, e - 6); c.fill()
    return done(s)


def gem():
    """輔助鑲的座。中間的顏色由程式填。"""
    s, c = sheet(9, 9)
    c.arc(4.5, 4.5, 4.5, 0, 7); fill(c, INK); c.arc(4.5, 4.5, 3.5, 0, 7); fill(c, BRASS); c.arc(4.5, 4.5, 2.6, 0, 7); fill(c, INK)
    return done(s)


def dash():
    """閃避的圖示：一隻鞋和後面拖著的風。"""
    s, c = sheet(18, 18)
    rect(c, 0, 0, 18, 18, (.07, .16, .19)); c.arc(10, 9, 8, 0, 7); fill(c, (.13, .32, .33))
    for y, x, w in ((5, 1, 6), (8.5, 0, 6), (12, 1, 5)):
        rect(c, x, y, w, 1.3, (.62, 1, .86))
    shoe = [(8, 3), (12, 3), (12, 8), (16, 10), (16.6, 13), (7.6, 13), (7, 9)]
    c.move_to(*shoe[0]); [c.line_to(*p) for p in shoe[1:]]; c.close_path(); fill(c, (.90, .84, .70), keep=True); stroke(c, 1.2, INK)
    rect(c, 7, 13, 10, 2, INK); rect(c, 7.5, 13, 9, 1, (.62, .34, .22))
    return done(s)


# ---- 票根 ----
STUB = 146


def stub(part):
    h = dict(top=8, mid=8, end=10)[part]
    s, c = sheet(STUB, h)
    if part == 'top':
        poly(c, [(3, 0), (STUB - 3, 0), (STUB, 3), (STUB, h), (0, h), (0, 3)], INK)
        poly(c, [(3.4, 1), (STUB - 3.4, 1), (STUB - 1, 3.4), (STUB - 1, h), (1, h), (1, 3.4)], PAPER)
        rect(c, 4, 1, STUB - 8, 1, PAPER3); rect(c, 4, 4, STUB - 8, 1, (.50, .32, .30)); rect(c, 4, 4, 1, 4, (.50, .32, .30)); rect(c, STUB - 5, 4, 1, 4, (.50, .32, .30))
    elif part == 'mid':
        rect(c, 0, 0, STUB, h, INK); rect(c, 1, 0, STUB - 2, h, PAPER)
        rect(c, 4, 0, 1, h, (.50, .32, .30)); rect(c, STUB - 5, 0, 1, h, (.50, .32, .30)); rect(c, STUB - 2, 0, 1, h, PAPER2)
    else:
        # 撕開的那一邊：一排小洞撕過去的鋸齒。
        rnd = random.Random(3); edge = [(x, 5 + (x // 3 % 2) * 2.4 + rnd.random() * 1.2) for x in range(0, STUB + 1, 3)]
        c.move_to(0, 0); [c.line_to(x, y + 1.6) for x, y in edge]; c.line_to(STUB, 0); c.close_path(); fill(c, INK)
        c.move_to(1, 0); [c.line_to(min(max(x, 1), STUB - 1), y) for x, y in edge]; c.line_to(STUB - 1, 0); c.close_path(); fill(c, PAPER)
        rect(c, 4, 0, 1, 2, (.50, .32, .30)); rect(c, STUB - 5, 0, 1, 2, (.50, .32, .30)); rect(c, 4, 1, STUB - 8, 1, (.50, .32, .30)); rect(c, STUB - 2, 0, 1, 4, PAPER2)
    return done(s)


def seal():
    """第幾階的紅章。數字由程式寫。"""
    s, c = sheet(24, 24)
    c.arc(12, 12, 10.6, 0, 7); stroke(c, 1.5, RED); c.arc(12, 12, 8.4, 0, 7); stroke(c, .8, RED)
    for a, r in ((.5, 10.5), (3.9, 10.2), (2.2, 8.3)):
        c.arc(12 + r * math.cos(a), 12 + r * math.sin(a), 1, 0, 7); fill(c, PAPER)
    return done(s)


# ---- 小地圖和王 ----
def corner():
    s, c = sheet(14, 14)
    poly(c, [(0, 0), (14, 0), (14, 4), (9, 4), (4, 9), (4, 14), (0, 14)], INK)
    poly(c, [(1, 1), (13, 1), (13, 3), (8.6, 3), (3, 8.6), (3, 13), (1, 13)], BRASS)
    rect(c, 1, 1, 12, 1, BRASS3); rect(c, 1, 1, 1, 12, BRASS3)
    c.arc(4, 4, 1.3, 0, 7); fill(c, INK)
    return done(s)


def bar_end():
    """血條左端，右端由程式翻過來。"""
    s, c = sheet(16, 16)
    poly(c, [(0, 8), (5, 1), (12, 1), (16, 3), (16, 13), (12, 15), (5, 15)], INK)
    poly(c, [(1.3, 8), (5.5, 2), (11.6, 2), (15, 4), (15, 12), (11.6, 14), (5.5, 14)], BRASS)
    poly(c, [(1.3, 8), (5.5, 2), (11.6, 2), (15, 4), (11, 3.4), (6.2, 3.6), (3, 8)], BRASS3)
    poly(c, [(5, 8), (8, 4.8), (11, 8), (8, 11.2)], INK); poly(c, [(6.2, 8), (8, 6), (9.8, 8), (8, 10)], RED)
    return done(s)


def medal():
    """王旁邊的圓框，裡面是那位客人抵押的東西。"""
    s, c = sheet(34, 34)
    c.arc(17, 17, 16.6, 0, 7); fill(c, INK); c.arc(17, 17, 15.4, 0, 7); ramp(c, 2, 32, BRASS3, BRASS, BRASS2); c.fill()
    c.arc(17, 17, 13, 0, 7); fill(c, INK); c.arc(17, 17, 12, 0, 7); ramp(c, 5, 29, (.34, .12, .18), (.12, .05, .12)); c.fill()
    for i in range(8):
        a = i * math.pi / 4 + .39; c.arc(17 + 14.3 * math.cos(a), 17 + 14.3 * math.sin(a), .8, 0, 7); fill(c, INK)
    return done(s)


# ---- 12 像素的小圖示 ----
def small(draw):
    def make():
        s, c = sheet(12, 12); draw(c); return done(s)
    return make


def shard(c):
    poly(c, [(6, 0), (10.6, 4.6), (7.4, 12), (3, 10), (1.4, 4.4)], INK); poly(c, [(6, 1.2), (9.4, 4.8), (6.9, 10.6), (3.9, 9.4), (2.6, 4.7)], (.56, .44, .92)); poly(c, [(6, 1.2), (6.2, 6), (3.9, 9.4), (2.6, 4.7)], (.84, .78, 1))


def bag(c):
    rect(c, 0, 3, 12, 9, INK); rect(c, 3, 0, 6, 4, INK); rect(c, 4.2, 1.2, 3.6, 2, PAPER2); rect(c, 1, 4, 10, 7, (.55, .32, .17)); rect(c, 1, 4, 10, 1, (.80, .54, .30)); rect(c, 1, 7, 10, 1, INK); rect(c, 5, 6, 2, 3, BRASS3)


def fallen(c):
    """打倒：一隻閉上的眼睛。"""
    c.move_to(1, 5); c.curve_to(3.4, 9.4, 8.6, 9.4, 11, 5); stroke(c, 3, INK, keep=True); stroke(c, 1.4, (.95, .56, .52))
    for a, b in (((2.4, 8), (1.2, 9.8)), ((6, 9), (6, 11)), ((9.6, 8), (10.8, 9.8))):
        c.move_to(*a); c.line_to(*b); stroke(c, 1.2, (.95, .56, .52))


def goal(c):
    poly(c, [(6, 0), (12, 6), (6, 12), (0, 6)], INK); poly(c, [(6, 1.6), (10.4, 6), (6, 10.4), (1.6, 6)], (1, .80, .38)); poly(c, [(6, 1.6), (6, 6), (1.6, 6)], (1, .95, .74))


def rule(c):
    c.arc(6, 6, 6, 0, 7); fill(c, INK); c.arc(6, 6, 4.8, 0, 7); fill(c, (.74, .88, 1)); c.arc(8.2, 4.6, 3.9, 0, 7); fill(c, INK)


def coin(c):
    c.arc(6, 6, 6, 0, 7); fill(c, INK); c.arc(6, 6, 4.8, 0, 7); fill(c, BRASS); c.arc(5.4, 5.4, 3.4, 0, 7); fill(c, BRASS3); rect(c, 5, 4, 2, 4, BRASS2)


def talent(c):
    star = [(6 + (5.6 if i % 2 == 0 else 2.5) * math.sin(i * math.pi / 4), 6 - (5.6 if i % 2 == 0 else 2.5) * math.cos(i * math.pi / 4)) for i in range(8)]
    c.move_to(*star[0]); [c.line_to(*p) for p in star[1:]]; c.close_path(); fill(c, (.60, 1, .84), keep=True); stroke(c, .9, INK)


def glow(c):
    """手電筒剩多亮。"""
    c.arc(6, 5, 4.8, 0, 7); fill(c, INK); c.arc(6, 5, 3.7, 0, 7); fill(c, (1, .86, .50)); rect(c, 3.4, 8, 5.2, 4, INK); rect(c, 4.4, 8.4, 3.2, 1, BRASS); rect(c, 4.4, 10, 3.2, 1, BRASS)


# ---- 鋪子各個畫面共用的零件 ----
# 會變大小的（紙、木板、牌子……）都切成九宮格：四角不動，邊和中間重複鋪。
# 邊有多寬寫在 hud_art.gd 的 EDGES，中間那塊的花紋要左右、上下接得起來。
LEATHER, LEATHER2, LEATHER3 = (.13, .25, .26), (.08, .16, .18), (.22, .38, .38)
LINE = (.50, .32, .30)


def page():
    """一張紙：和票根同一種紙、同一條框線。"""
    e = 48; s, c = sheet(e, e); rnd = random.Random(11)
    poly(c, [(2, 0), (e - 2, 0), (e, 2), (e, e - 2), (e - 2, e), (2, e), (0, e - 2), (0, 2)], INK)
    rect(c, 1, 2, e - 2, e - 4, PAPER); rect(c, 2, 1, e - 4, e - 2, PAPER)
    for _ in range(16):
        x, y = rnd.randrange(8, 38), rnd.randrange(8, 40)
        rect(c, x, y, rnd.choice((1, 2)), 1, rnd.choice((PAPER3, PAPER2)), .28)
    rect(c, 2, 1, e - 4, 1, PAPER3); rect(c, 1, 2, 1, e - 4, PAPER3)
    rect(c, 2, e - 2, e - 4, 1, PAPER2); rect(c, e - 2, 2, 1, e - 4, PAPER2)
    for x, y, w, h in ((5, 4, e - 10, 1), (5, e - 5, e - 10, 1), (4, 5, 1, e - 10), (e - 5, 5, 1, e - 10)):
        rect(c, x, y, w, h, LINE)
    return done(s)


def wood():
    """木板：工作台、架子、箱子都是這一塊。一片 16 像素高，釘子在四角。"""
    e = 64; s, c = sheet(e, e); rnd = random.Random(23)
    tones = ((.31, .18, .13), (.27, .155, .12), (.29, .165, .125))
    rect(c, 0, 0, e, e, INK)
    for row in range(-1, 4):
        y = 8 + row * 16; tone = tones[row % 3]
        rect(c, 1, y, e - 2, 16, tone); rect(c, 1, y, e - 2, 1, WOOD2); rect(c, 1, y + 1, e - 2, 1, WOOD3, .55)
        for _ in range(7):
            x, w, g = rnd.randrange(0, 48), rnd.randrange(8, 26), y + rnd.randrange(3, 15)
            for shift in (-48, 0, 48):
                a, b = max(x + shift + 8, 1), min(x + shift + 8 + w, e - 1)
                if b > a:
                    rect(c, a, g, b - a, 1, rnd.choice((WOOD2, WOOD2, WOOD3)), .5)
        joint = (20, 44, 32)[row % 3]
        rect(c, joint, y + 1, 1, 15, WOOD2)
    rect(c, 0, 0, e, 1, INK); rect(c, 0, e - 1, e, 1, INK); rect(c, 0, 0, 1, e, INK); rect(c, e - 1, 0, 1, e, INK)
    rect(c, 1, 1, e - 2, 1, (.58, .37, .22)); rect(c, 1, 2, e - 2, 1, WOOD3); rect(c, 1, 1, 1, e - 2, WOOD3)
    rect(c, 1, e - 4, e - 2, 3, WOOD2); rect(c, 1, e - 5, e - 2, 1, (.15, .08, .09)); rect(c, e - 2, 1, 1, e - 2, WOOD2)
    for x in (4, e - 6):
        for y in (4, e - 9):
            rect(c, x - 1, y - 1, 4, 4, INK); rect(c, x, y, 2, 2, BRASS); rect(c, x, y, 1, 1, BRASS3)
    return done(s)


def recess():
    """木頭上挖下去的一格，架子的格子、箱子裡面用。"""
    e = 24; s, c = sheet(e, e)
    rect(c, 0, 0, e, e, WOOD3); rect(c, 0, 0, e, 1, WOOD2); rect(c, 0, 0, 1, e, WOOD2)
    rect(c, 1, 1, e - 2, e - 2, INK); rect(c, 2, 2, e - 4, e - 4, (.115, .075, .125))
    rect(c, 2, 2, e - 4, 2, (.055, .035, .075)); rect(c, 2, 4, e - 4, 1, (.085, .055, .10)); rect(c, 2, 2, 1, e - 4, (.075, .05, .09))
    return done(s)


def plate(is_on):
    """釘著銅邊的深色牌子：能按的東西都是它。選到的換成亮的那塊。"""
    e = 24; s, c = sheet(e, e)
    edge, light, dark = (BRASS3, (1, .96, .78), BRASS) if is_on else (BRASS2, (.62, .41, .19), (.33, .20, .13))
    body, top = ((.25, .155, .165), (.36, .23, .19)) if is_on else ((.125, .085, .145), (.165, .115, .18))
    cut = lambda i: [(2 + i, i), (e - 2 - i, i), (e - i, 2 + i), (e - i, e - 2 - i), (e - 2 - i, e - i), (2 + i, e - i), (i, e - 2 - i), (i, 2 + i)]
    poly(c, cut(0), INK); poly(c, cut(1), edge)
    rect(c, 3, 1, e - 6, 1, light); rect(c, 1, 3, 1, e - 6, light); rect(c, 3, e - 2, e - 6, 1, dark); rect(c, e - 2, 3, 1, e - 6, dark)
    if is_on:
        rect(c, 2, 2, e - 4, e - 4, edge); rect(c, 3, 3, e - 6, e - 6, INK); rect(c, 4, 4, e - 8, e - 8, body); rect(c, 4, 4, e - 8, 1, top)
    else:
        rect(c, 2, 2, e - 4, e - 4, INK); rect(c, 3, 3, e - 6, e - 6, body); rect(c, 3, 3, e - 6, 1, top)
    return done(s)


def key():
    """按鍵：象牙色的打字機鍵帽，字由程式寫。"""
    s, c = sheet(16, 16); e = 16
    poly(c, [(2, 0), (e - 2, 0), (e, 2), (e, e - 2), (e - 2, e), (2, e), (0, e - 2), (0, 2)], INK)
    rect(c, 1, 2, e - 2, e - 4, PAPER2); rect(c, 2, 1, e - 4, e - 2, PAPER2)
    rect(c, 2, 1, e - 4, 11, PAPER); rect(c, 1, 2, e - 2, 9, PAPER); rect(c, 2, 1, e - 4, 1, (1, .97, .86)); rect(c, 2, e - 2, e - 4, 1, BRASS2)
    return done(s)


def cover():
    """帳本的皮面，四角包銅。"""
    e = 32; s, c = sheet(e, e)
    rect(c, 0, 0, e, e, INK); rect(c, 1, 1, e - 2, e - 2, LEATHER); rect(c, 1, 1, e - 2, 1, LEATHER3); rect(c, 1, e - 3, e - 2, 2, LEATHER2)
    for m in range(4):
        c.save(); c.translate(e / 2, e / 2); c.scale(-1 if m % 2 else 1, -1 if m > 1 else 1); c.translate(-e / 2, -e / 2)
        poly(c, [(0, 0), (11, 0), (0, 11)], INK); poly(c, [(1, 1), (9, 1), (1, 9)], BRASS); poly(c, [(1, 1), (9, 1), (8, 2), (2, 2), (2, 8), (1, 9)], BRASS3)
        c.restore()
    return done(s)


JW, JH = 20, 26


def jar(part):
    """收押的夢。back 是空罐子，glow 是裡面的光（灰階，由程式染色），front 是玻璃和軟木塞。"""
    s, c = sheet(JW, JH)

    def body(g):
        c.move_to(5 - g, 6 - g); c.line_to(15 + g, 6 - g); c.curve_to(19 + g, 8, 19 + g, 9, 19 + g, 12); c.line_to(19 + g, 22)
        c.curve_to(19 + g, 25 + g, 18, 25 + g, 16, 25 + g); c.line_to(4, 25 + g); c.curve_to(2, 25 + g, 1 - g, 25 + g, 1 - g, 22); c.line_to(1 - g, 12); c.curve_to(1 - g, 9, 1 - g, 8, 5 - g, 6 - g); c.close_path()
    if part == 'back':
        body(.6); fill(c, INK); body(-.6); ramp(c, 6, 25, (.20, .21, .30), (.13, .12, .20)); c.fill()
    elif part == 'glow':
        body(-1); c.clip(); g = cairo.RadialGradient(10, 17, 1, 10, 17, 10)
        for at, v, a in ((0, 1, 1), (.35, .92, 1), (.62, .62, 1), (1, .34, 1)):
            g.add_color_stop_rgba(at, v, v, v, a)
        c.set_source(g); c.paint(); c.arc(9, 15.5, 2, 0, 7); fill(c, (1, 1, 1))
        for x, y in ((5, 12), (14, 11), (15, 20), (5, 21)):
            rect(c, x, y, 1, 1, (1, 1, 1))
    else:
        c.move_to(4, 11); c.line_to(4, 20); stroke(c, 1.3, (1, 1, 1), 1); rect(c, 15, 21, 1, 2, (1, 1, 1))
        rect(c, 4, 0, 12, 7, INK); rect(c, 5, 1, 10, 4, (.66, .46, .28)); rect(c, 5, 1, 10, 1, (.86, .66, .42)); rect(c, 7, 3, 1, 1, WOOD); rect(c, 12, 2, 1, 1, WOOD); rect(c, 4, 5, 12, 1, PAPER2)
    return done(s)


def socket():
    s, c = sheet(17, 17)
    c.arc(8.5, 8.5, 8.3, 0, 7); fill(c, INK); c.arc(8.5, 8.5, 7.3, 0, 7); ramp(c, 1, 16, BRASS3, BRASS, BRASS2); c.fill(); c.arc(8.5, 8.5, 5.6, 0, 7); fill(c, INK); c.arc(8.5, 8.8, 4.6, 0, 7); fill(c, (.13, .09, .15))
    return done(s)


def bead():
    """輔助的寶石，灰階，由程式染色。"""
    s, c = sheet(17, 17)
    c.arc(8.5, 8.5, 4.6, 0, 7); fill(c, (.55, .55, .55)); c.arc(8.2, 8, 3.8, 0, 7); fill(c, (.86, .86, .86)); c.arc(7, 6.8, 1.4, 0, 7); fill(c, (1, 1, 1))
    return done(s)


def shard_big():
    """一塊碎屑，灰階，由程式染成四種顏色。"""
    s, c = sheet(26, 30)
    out = [(13, 1), (23, 11), (17, 28), (7, 24), (3, 10)]; inn = [(13, 3), (21.3, 11.4), (16, 26), (8.4, 22.8), (5, 10.6)]
    poly(c, out, INK); poly(c, inn, (.62, .62, .62)); poly(c, [(13, 3), (13.6, 14), (8.4, 22.8), (5, 10.6)], (1, 1, 1)); poly(c, [(13, 3), (21.3, 11.4), (13.6, 14)], (.82, .82, .82))
    return done(s)


def latch():
    """木箱正面的銅扣。"""
    s, c = sheet(26, 24)
    rect(c, 4, 0, 18, 24, INK); rect(c, 5, 1, 16, 22, BRASS); rect(c, 5, 1, 16, 2, BRASS3); rect(c, 5, 1, 2, 22, BRASS3); rect(c, 5, 21, 16, 2, BRASS2)
    c.arc(13, 11, 4, 0, 7); fill(c, INK); rect(c, 12, 11, 2, 8, INK); rect(c, 0, 4, 5, 6, INK); rect(c, 21, 4, 5, 6, INK); rect(c, 1, 5, 4, 4, BRASS2); rect(c, 21, 5, 4, 4, BRASS2)
    return done(s)


PARTS = dict(
    lantern_back=lantern_back, lantern_night=lantern_night, lantern_dawn=lantern_dawn, lantern_front=lantern_front, moon=moon,
    tray_left=lambda: tray(12, -1), tray_mid=lambda: tray(8, 0), tray_right=lambda: tray(12, 1),
    slot=lambda: slot(30), slot_small=lambda: slot(24), gem=gem, dash=dash,
    stub_top=lambda: stub('top'), stub_mid=lambda: stub('mid'), stub_end=lambda: stub('end'), seal=seal,
    corner=corner, bar_end=bar_end, medal=medal,
    shard=small(shard), bag=small(bag), fallen=small(fallen), goal=small(goal), rule=small(rule), coin=small(coin), talent=small(talent), glow=small(glow),
    page=page, wood=wood, recess=recess, plate=lambda: plate(False), plate_on=lambda: plate(True), key=key, cover=cover,
    jar_back=lambda: jar('back'), jar_glow=lambda: jar('glow'), jar_front=lambda: jar('front'), socket=socket, bead=bead, shard_big=shard_big, latch=latch)

if __name__ == '__main__':
    images = {name: make() for name, make in PARTS.items()}
    x = y = row = 0; spots = {}
    for name, im in sorted(images.items(), key=lambda e: -e[1].height):
        if x + im.width > 256:
            x, y, row = 0, y + row + 1, 0
        spots[name] = (x, y, *im.size); x += im.width + 1; row = max(row, im.height)
    atlas = Image.new('RGBA', (256, y + row))
    for name, im in images.items():
        atlas.paste(im, spots[name][:2])
    os.makedirs(f'{ROOT}/art/ui', exist_ok=True); atlas.save(f'{ROOT}/art/ui/hud.png')
    lines = ',\n'.join(f'&"{n}": Rect2({a}, {b}, {w}, {h})' for n, (a, b, w, h) in spots.items())
    with open(f'{ROOT}/data/hud_art.tres', 'w', encoding='utf8', newline='\n') as f:
        f.write('[gd_resource type="Resource" script_class="HudArt" load_steps=3 format=3]\n\n'
                '[ext_resource type="Script" path="res://scripts/ui/hud_art.gd" id="1"]\n'
                '[ext_resource type="Texture2D" path="res://art/ui/hud.png" id="2"]\n\n'
                '[resource]\nscript = ExtResource("1")\natlas = ExtResource("2")\n'
                'spots = Dictionary[StringName, Rect2]({\n' + lines + '\n})\n')
