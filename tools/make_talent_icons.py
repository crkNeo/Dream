"""天賦樹的圖示、銅座和琺瑯底，寫成 art/ui/talents.png。

用法：python tools/make_talent_icons.py（要有 cairo）
每格 192 像素，一排 8 格。中間那盞燈是 talent_heart.png，每格 384 像素：銅輪、燈座、玻璃、八格火焰。順序在 NAMES，talent_view.gd 的 CELLS 要一樣。
圖示是白的，遊戲裡再上色。使用者生的正式圖到了，照同樣的格子蓋掉就好。
"""

import math
from pathlib import Path

import cairo

OUT = Path(__file__).resolve().parent.parent / "art" / "ui" / "talents.png"
CELL, ACROSS, TAU = 96, 8, math.tau
FINE = 2
NAMES = [
    "brave", "vision", "calm", "damage", "melee", "spell", "ranged", "crit_rate",
    "crit_damage", "speed", "cooldown", "repeat", "sleep", "tough", "move", "fear",
    "fear_damage", "desire", "desire_time", "vicious", "endless", "foretold", "lucid", "beloved",
    "seat_0", "seat_1", "seat_2", "fill_0", "fill_1", "fill_2", "gem", "glow",
]


def paper(wide, tall):
    """介面在 1080p 是 3 倍大，畫細一點才不會糊。"""
    face = cairo.ImageSurface(cairo.FORMAT_ARGB32, wide * FINE, tall * FINE)
    face.set_device_scale(FINE, FINE)
    return face


def poly(c, points, close=True):
    c.move_to(*points[0])
    for point in points[1:]:
        c.line_to(*point)
    if close:
        c.close_path()


def ring(c, x, y, r, back=False):
    c.new_sub_path()
    (c.arc_negative if back else c.arc)(x, y, r, TAU if back else 0, 0 if back else TAU)


def star(c, x, y, long, short, count, turn=-math.pi / 2):
    poly(c, [
        (x + math.cos(turn + math.pi * i / count) * (short if i % 2 else long),
         y + math.sin(turn + math.pi * i / count) * (short if i % 2 else long))
        for i in range(count * 2)
    ])


def heart(c, x, y, s):
    c.move_to(x, y + s)
    c.curve_to(x - s * 1.5, y, x - s * 1.1, y - s * 1.05, x - s * .45, y - s * .9)
    c.curve_to(x - s * .2, y - s * .85, x - s * .05, y - s * .65, x, y - s * .45)
    c.curve_to(x + s * .05, y - s * .65, x + s * .2, y - s * .85, x + s * .45, y - s * .9)
    c.curve_to(x + s * 1.1, y - s * 1.05, x + s * 1.5, y, x, y + s)
    c.close_path()


def eye(c, x, y, w, h):
    c.move_to(x - w, y)
    c.curve_to(x - w * .4, y - h * 1.3, x + w * .4, y - h * 1.3, x + w, y)
    c.curve_to(x + w * .4, y + h * 1.3, x - w * .4, y + h * 1.3, x - w, y)
    c.close_path()


# 每個圖示回傳兩件事：先畫實心的形狀，再把刻痕挖掉。座標 -1 到 1。
def brave(c):  # 提燈
    c.new_sub_path(); c.arc(0, -.55, .3, math.pi, TAU); c.arc_negative(0, -.55, .19, TAU, math.pi); c.close_path()
    poly(c, [(-.38, -.42), (-.22, -.62), (.22, -.62), (.38, -.42)])
    poly(c, [(-.44, -.36), (.44, -.36), (.56, .48), (-.56, .48)])
    poly(c, [(-.62, .56), (.62, .56), (.62, .76), (-.62, .76)])
    yield
    c.move_to(0, -.24); c.curve_to(.38, .1, .3, .38, 0, .38); c.curve_to(-.3, .38, -.3, .1, 0, -.24); c.close_path()
    c.fill()
    yield
    c.move_to(0, .02); c.curve_to(.16, .16, .12, .32, 0, .32); c.curve_to(-.12, .32, -.14, .16, 0, .02); c.fill()


def vision(c):  # 雲裡的星
    for x, y, r in [(-.42, .12, .34), (0, -.2, .46), (.44, .08, .36), (0, .2, .4)]:
        ring(c, x, y, r); c.close_path()
    poly(c, [(-.42, .2), (.44, .2), (.44, .45), (-.42, .45)])
    ring(c, -.42, .68, .12); ring(c, -.68, .84, .07)
    yield
    star(c, 0, .02, .42, .13, 4); c.fill()


def calm(c):  # 不晃的蠟燭
    c.move_to(0, -.92); c.curve_to(.36, -.5, .26, -.22, 0, -.22); c.curve_to(-.26, -.22, -.36, -.5, 0, -.92); c.close_path()
    poly(c, [(-.25, -.12), (.25, -.12), (.25, .55), (-.25, .55)])
    c.move_to(-.7, .55); c.line_to(.7, .55); c.curve_to(.6, .85, .3, .85, 0, .85); c.curve_to(-.3, .85, -.6, .85, -.7, .55); c.close_path()
    yield
    c.set_line_width(.08); c.move_to(.08, -.12); c.line_to(.08, .15); c.move_to(-.7, .56); c.line_to(.7, .56); c.stroke()


def damage(c):  # 三道爪痕
    for x, s in [(-.5, .82), (0, 1), (.5, .82)]:
        c.move_to(x + .28 * s, -.85 * s); c.curve_to(x + .2, -.2, x, .3, x - .3 * s, .88 * s)
        c.curve_to(x - .22, .2, x - .12, -.3, x + .28 * s, -.85 * s); c.close_path()
    yield


def melee(c):  # 劍
    poly(c, [(.88, -.88), (.8, -.5), (-.16, .42), (-.42, .16), (.5, -.8)])
    poly(c, [(-.66, .02), (-.52, -.12), (.12, .52), (-.02, .66)])
    poly(c, [(-.42, .28), (-.28, .42), (-.62, .76), (-.76, .62)])
    ring(c, -.76, .76, .14)
    yield
    c.set_line_width(.07); c.move_to(.7, -.7); c.line_to(-.18, .18); c.stroke()


def spell(c):  # 漩渦
    points = []
    for i in range(90):
        a, r = i / 89 * TAU * 1.75, .06 + i / 89 * .84
        points.append((math.cos(a) * r, math.sin(a) * r))
    for i in range(89, -1, -1):
        a, r = i / 89 * TAU * 1.75, .06 + i / 89 * .84 - .02 - .3 * math.sin(i / 89 * math.pi) ** .7
        points.append((math.cos(a) * r, math.sin(a) * r))
    poly(c, points)
    star(c, .62, -.66, .3, .09, 4)
    yield


def ranged(c):  # 箭
    poly(c, [(.9, -.9), (.74, -.2), (.2, -.74)])
    poly(c, [(.46, -.6), (.6, -.46), (-.5, .64), (-.64, .5)])
    poly(c, [(-.34, .2), (-.34, .5), (-.7, .9), (-.72, .58)])
    poly(c, [(-.2, .34), (-.5, .34), (-.9, .7), (-.58, .72)])
    yield


def crit_rate(c):  # 準星
    ring(c, 0, 0, .68); ring(c, 0, 0, .5, True)
    for i in range(4):
        a = i * TAU / 4
        p = lambda r, s: (math.cos(a) * r - math.sin(a) * s, math.sin(a) * r + math.cos(a) * s)
        poly(c, [p(.98, -.1), p(.98, .1), p(.3, .04), p(.3, -.04)])
    ring(c, 0, 0, .17)
    yield


def crit_damage(c):  # 爆開
    star(c, 0, 0, .96, .4, 8, .1)
    yield
    star(c, 0, 0, .42, .15, 4); c.fill()


def speed(c):  # 往前衝的兩個箭頭
    for x in (-.18, .4):
        poly(c, [(x - .3, -.78), (x + .06, -.78), (x + .5, 0), (x + .06, .78), (x - .3, .78), (x + .12, 0)])
    for y, l in [(-.42, .8), (0, .95), (.42, .8)]:
        poly(c, [(-l, y), (-.42 + (.18 if y == 0 else 0), y - .09), (-.42 + (.18 if y == 0 else 0), y + .09)])
    yield


def cooldown(c):  # 沙漏
    for y in (-.92, .74):
        poly(c, [(-.6, y), (.6, y), (.6, y + .18), (-.6, y + .18)])
    c.move_to(-.46, -.66); c.line_to(.46, -.66); c.curve_to(.46, -.2, .12, -.12, .12, 0)
    c.curve_to(.12, .12, .46, .2, .46, .66); c.line_to(-.46, .66); c.curve_to(-.46, .2, -.12, .12, -.12, 0)
    c.curve_to(-.12, -.12, -.46, -.2, -.46, -.66); c.close_path()
    yield
    poly(c, [(-.3, -.56), (.3, -.56), (.27, -.4), (-.27, -.4)]); c.fill()
    c.move_to(-.3, .4); c.curve_to(-.1, .3, -.06, .16, 0, .1); c.curve_to(.06, .16, .1, .3, .3, .4); c.fill()


def repeat(c):  # 兩支繞圈的箭
    for turn in (0, math.pi):
        c.save(); c.rotate(turn)
        c.new_sub_path(); c.arc(0, 0, .78, math.radians(-160), math.radians(-38))
        c.line_to(.78, -.62); c.line_to(.66, .1); c.line_to(.02, -.2); c.line_to(.4, -.3)
        c.arc_negative(0, 0, .5, math.radians(-38), math.radians(-160)); c.close_path()
        c.restore()
    yield


def sleep(c):  # 月亮和 Z
    ring(c, -.16, .16, .76)
    yield
    ring(c, .2, -.14, .6); c.fill()
    yield
    for x, y, s in [(.02, -.32, .42), (.52, -.88, .34)]:
        poly(c, [(x, y), (x + s, y), (x + s, y + s * .28), (x + s * .5, y + s * .74), (x + s, y + s * .74),
                 (x + s, y + s), (x, y + s), (x, y + s * .72), (x + s * .5, y + s * .26), (x, y + s * .26)])
    c.fill()


def tough(c):  # 盾
    c.move_to(0, -.94); c.curve_to(.3, -.7, .6, -.66, .78, -.66); c.curve_to(.8, .1, .6, .62, 0, .95)
    c.curve_to(-.6, .62, -.8, .1, -.78, -.66); c.curve_to(-.6, -.66, -.3, -.7, 0, -.94); c.close_path()
    yield
    c.set_line_width(.08); c.move_to(0, -.68); c.curve_to(.2, -.52, .4, -.48, .55, -.47); c.curve_to(.55, .08, .4, .46, 0, .7)
    c.curve_to(-.4, .46, -.55, .08, -.55, -.47); c.curve_to(-.4, -.48, -.2, -.52, 0, -.68); c.stroke()
    star(c, 0, -.02, .36, .12, 4); c.fill()


def move(c):  # 長翅膀的鞋
    c.move_to(-.3, -.6); c.line_to(.16, -.6); c.line_to(.2, .04); c.curve_to(.5, .2, .92, .24, .92, .56)
    c.line_to(-.36, .56); c.close_path()
    poly(c, [(-.4, .64), (.94, .64), (.94, .82), (-.4, .82)])
    for y, l in [(-.42, .98), (-.14, .84), (.14, .7)]:
        c.move_to(-.36, y - .1); c.curve_to(-.6, y - .16, -.8, y - .22, -l, y - .3); c.curve_to(-.86, y, -.6, y + .14, -.36, y + .12); c.close_path()
    yield
    c.set_line_width(.06)
    for y in (-.36, -.16, .04):
        c.move_to(-.08, y); c.line_to(.18, y)
    c.stroke()


def fear(c):  # 黑暗裡的眼睛
    eye(c, 0, .1, .95, .56)
    for a in (-60, -30, 0, 30, 60):
        t = math.radians(a - 90)
        x, y = math.cos(t) * .6, .1 + math.sin(t) * .5
        poly(c, [(x - .09, y), (x + math.cos(t) * .42, y + math.sin(t) * .45), (x + .09, y)])
    yield
    ring(c, 0, .1, .36); c.fill()
    yield
    eye(c, 0, .1, .1, .22); c.fill()


def fear_damage(c):  # 尖叫的臉
    c.move_to(0, -.94); c.curve_to(.7, -.94, .78, -.3, .62, .1); c.curve_to(.5, .5, .4, .95, 0, .95)
    c.curve_to(-.4, .95, -.5, .5, -.62, .1); c.curve_to(-.78, -.3, -.7, -.94, 0, -.94); c.close_path()
    yield
    for s in (-1, 1):
        c.save(); c.translate(s * .28, -.28); c.rotate(s * .3); c.scale(.17, .25); ring(c, 0, 0, 1); c.restore()
    c.save(); c.translate(0, .42); c.scale(.2, .34); ring(c, 0, 0, 1); c.restore(); c.fill()


def desire(c):  # 被鉤住的心
    heart(c, 0, .08, .82)
    yield
    c.set_line_width(.11); c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.move_to(.12, -.42); c.line_to(.12, .22); c.curve_to(.12, .5, -.34, .5, -.34, .16); c.stroke()
    poly(c, [(-.5, .22), (-.32, -.06), (-.16, .2)]); c.fill()


def desire_time(c):  # 心裡的鐘
    heart(c, 0, .08, .82)
    yield
    ring(c, 0, -.02, .42); c.fill()
    yield
    c.set_line_width(.1); c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.move_to(0, -.28); c.line_to(0, 0); c.line_to(.2, .12); c.stroke()


def vicious(c):  # 咬自己尾巴的蛇
    c.new_sub_path(); c.arc(0, .06, .8, math.radians(-50), math.radians(250))
    c.arc_negative(0, .06, .52, math.radians(262), math.radians(-50)); c.close_path()
    c.move_to(-.36, -.92); c.curve_to(.0, -1.02, .34, -.86, .42, -.62); c.line_to(.1, -.56); c.line_to(.38, -.42)
    c.curve_to(.1, -.24, -.2, -.3, -.4, -.5); c.close_path()
    yield
    ring(c, 0, -.74, .08); c.fill()
    c.set_line_width(.05)
    for a in range(0, 240, 24):
        t = math.radians(a - 20)
        c.move_to(math.cos(t) * .56, .06 + math.sin(t) * .56); c.line_to(math.cos(t + .16) * .76, .06 + math.sin(t + .16) * .76)
    c.stroke()


def endless(c):  # 無限
    c.set_line_width(.27); c.move_to(0, 0)
    c.curve_to(.3, -.62, .82, -.5, .82, 0); c.curve_to(.82, .5, .3, .62, 0, 0)
    c.curve_to(-.3, -.62, -.82, -.5, -.82, 0); c.curve_to(-.82, .5, -.3, .62, 0, 0); c.close_path()
    path = c.copy_path(); c.new_path(); c.append_path(path)
    yield "stroke"
    c.set_line_width(.06); c.move_to(-.17, .24); c.line_to(.17, -.24); c.stroke()


def foretold(c):  # 牌上往下掉的人，影子先到了
    c.rotate(.14); poly(c, [(-.6, -.9), (.6, -.9), (.6, .9), (-.6, .9)])
    yield
    c.set_line_width(.06); poly(c, [(-.49, -.79), (.49, -.79), (.49, .79), (-.49, .79)]); c.stroke()
    ring(c, 0, .22, .14); c.fill()
    c.set_line_width(.13); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.move_to(0, .06); c.line_to(0, -.22); c.line_to(-.2, -.6); c.move_to(0, -.22); c.line_to(.22, -.56)
    c.move_to(-.32, .18); c.line_to(0, -.02); c.line_to(.32, .18); c.stroke()
    c.save(); c.translate(0, .6); c.scale(.34, .08); ring(c, 0, 0, 1); c.restore(); c.fill()


def lucid(c):  # 窗裡的太陽
    c.move_to(-.7, .9); c.line_to(-.7, -.2); c.curve_to(-.7, -1.12, .7, -1.12, .7, -.2); c.line_to(.7, .9); c.close_path()
    yield
    c.move_to(-.54, .74); c.line_to(-.54, -.2); c.curve_to(-.54, -.92, .54, -.92, .54, -.2); c.line_to(.54, .74); c.close_path(); c.fill()
    yield
    c.new_sub_path(); c.arc(0, .42, .28, math.pi, TAU); c.close_path(); c.fill()
    for a in range(200, 341, 28):
        t = math.radians(a); poly(c, [(math.cos(t - .12) * .36, .42 + math.sin(t - .12) * .36), (math.cos(t) * .74, .42 + math.sin(t) * .74), (math.cos(t + .12) * .36, .42 + math.sin(t + .12) * .36)])
    c.fill(); poly(c, [(-.54, .42), (.54, .42), (.54, .54), (-.54, .54)]); c.fill()


def beloved(c):  # 嘴唇
    c.move_to(-.95, .02); c.curve_to(-.6, -.3, -.4, -.56, -.2, -.54); c.curve_to(-.1, -.53, -.04, -.46, 0, -.42)
    c.curve_to(.04, -.46, .1, -.53, .2, -.54); c.curve_to(.4, -.56, .6, -.3, .95, .02)
    c.curve_to(.6, .5, .3, .62, 0, .62); c.curve_to(-.3, .62, -.6, .5, -.95, .02); c.close_path()
    yield
    c.set_line_width(.09); c.move_to(-.8, .02); c.curve_to(-.4, -.08, -.14, .02, 0, .08); c.curve_to(.14, .02, .4, -.08, .8, .02); c.stroke()
    c.set_line_width(.06); c.set_line_cap(cairo.LINE_CAP_ROUND); c.move_to(.12, .4); c.curve_to(.3, .38, .4, .3, .5, .22); c.stroke()


def glyph(draw):
    """實心形狀，下半硬邊暗一階，外面一圈深色。刻痕是挖空的。"""
    face = paper(CELL, CELL)
    c = cairo.Context(face)
    c.translate(CELL / 2, CELL / 2); c.scale(CELL * .4, CELL * .4)
    steps = draw(c)
    kind = next(steps)
    shape = c.copy_path()
    c.set_source_rgb(1, 1, 1)
    c.stroke() if kind == "stroke" else c.fill()
    c.set_operator(cairo.OPERATOR_ATOP); c.set_source_rgb(.66, .62, .7)
    c.move_to(-1.3, .5); c.line_to(1.3, -.12); c.line_to(1.3, 1.3); c.line_to(-1.3, 1.3); c.fill()
    # 交替：挖掉、補回、挖掉……
    cut = True
    while True:
        c.set_operator(cairo.OPERATOR_CLEAR if cut else cairo.OPERATOR_OVER); c.set_source_rgb(1, 1, 1)
        try:
            next(steps)
        except StopIteration:
            break
        cut = not cut
    whole = paper(CELL, CELL)
    d = cairo.Context(whole)
    for i in range(16):
        a = i * TAU / 16
        d.set_source_rgb(.04, .02, .06); d.mask_surface(face, math.cos(a) * 3.2, math.sin(a) * 3.2)
    d.set_source_surface(face); d.paint()
    del shape
    return whole


BRASS = [(0, (1, .9, .62)), (.3, (.86, .62, .3)), (.55, (.5, .31, .15)), (.8, (.74, .5, .24)), (1, (.34, .2, .12))]


def brass(c, top=-44, low=44):
    metal = cairo.LinearGradient(-12, top, 12, low)
    for at, rgb in BRASS:
        metal.add_color_stop_rgb(at, *rgb)
    c.set_source(metal)


def edge(c, width=3.0):
    path = c.copy_path(); c.fill_preserve(); c.set_source_rgb(.05, .025, .07); c.set_line_width(width); c.stroke(); del path


def rim(c, big, small):
    brass(c); ring(c, 0, 0, big); ring(c, 0, 0, small, True); edge(c)
    c.set_line_width(1.6); c.set_source_rgba(1, .95, .75, .85); c.arc(0, 0, (big + small) / 2 + 1, math.radians(195), math.radians(300)); c.stroke()


def seat(kind):
    face = paper(CELL, CELL); c = cairo.Context(face)
    c.translate(CELL / 2, CELL / 2); c.set_line_join(cairo.LINE_JOIN_ROUND)
    if kind == 0:
        rim(c, 40, 31)
        for i in range(4):
            a = i * TAU / 4 + TAU / 8
            brass(c); ring(c, math.cos(a) * 38, math.sin(a) * 38, 5); edge(c, 2)
    elif kind == 1:
        for i in range(8):
            c.save(); c.rotate(i * TAU / 8); brass(c)
            c.move_to(-12, -31); c.curve_to(-13, -41, -5, -43, 0, -47); c.curve_to(5, -43, 13, -41, 12, -31); c.close_path(); edge(c, 2.4)
            c.set_line_width(1.6); c.set_source_rgba(.08, .04, .08, .8); c.move_to(0, -43); c.line_to(0, -36); c.stroke(); c.restore()
        rim(c, 36, 29)
    else:
        for i in range(4):
            c.save(); c.rotate(i * TAU / 4); brass(c)
            c.move_to(-9, -34); c.curve_to(-15, -44, -4, -44, 0, -48); c.curve_to(4, -44, 15, -44, 9, -34); c.close_path(); edge(c, 2.4); c.restore()
        brass(c); poly(c, [(0, -44), (44, 0), (0, 44), (-44, 0)]); poly(c, [(0, -33), (-33, 0), (0, 33), (33, 0)]); edge(c)
        c.set_line_width(1.8); c.set_source_rgba(1, .95, .75, .85); c.move_to(-36, -2); c.line_to(-2, -36); c.stroke()
        for x, y in [(23, 23), (-23, 23), (23, -23), (-23, -23)]:
            brass(c); ring(c, x, y, 5.5); edge(c, 2)
    return face


def fill(kind):
    """琺瑯底：白的，邊緣暗、上面有一道硬的反光。"""
    face = paper(CELL, CELL); c = cairo.Context(face)
    c.translate(CELL / 2, CELL / 2)
    size = [32, 30, 35][kind]
    poly(c, [(0, -size), (size, 0), (0, size), (-size, 0)]) if kind == 2 else ring(c, 0, 0, size)
    c.clip()
    lamp = cairo.RadialGradient(0, -8, 2, 0, 0, size * (1 if kind < 2 else .8))
    lamp.add_color_stop_rgb(0, 1, 1, 1); lamp.add_color_stop_rgb(.55, .72, .72, .72); lamp.add_color_stop_rgb(1, .3, .3, .34)
    c.set_source(lamp); c.paint()
    c.set_source_rgba(1, 1, 1, .22); c.move_to(-50, -8); c.curve_to(-20, -20, 20, -20, 50, -8); c.line_to(50, -50); c.line_to(-50, -50); c.fill()
    return face


def gem():
    """中間那圈的寶石，白的，遊戲裡上色。"""
    face = paper(CELL, CELL); c = cairo.Context(face); c.translate(CELL / 2, CELL / 2); c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_source_rgb(.75, .75, .78); poly(c, [(0, -40), (30, 0), (0, 40), (-30, 0)]); edge(c, 7)
    for shade, points in [(1, [(0, -40), (0, 0), (-30, 0)]), (.88, [(0, -40), (30, 0), (0, 0)]), (.45, [(0, 40), (30, 0), (0, 0)]), (.6, [(0, 40), (-30, 0), (0, 0)])]:
        c.set_source_rgb(shade, shade, shade); poly(c, points); c.fill()
    return face


def glow():
    face = paper(CELL, CELL); c = cairo.Context(face)
    lamp = cairo.RadialGradient(48, 48, 8, 48, 48, 48)
    for at, a in [(0, .9), (.45, .5), (.75, .14), (1, 0)]:
        lamp.add_color_stop_rgba(at, 1, 1, 1, a)
    c.set_source(lamp); c.paint()
    return face


# ---- 正中間的燈：銅輪、燈座、六格火焰，另外存一張大的 ----


def engrave(c, r, count, long, wide, turn=0.0):
    for i in range(count):
        c.save(); c.rotate(turn + i * TAU / count); c.move_to(0, -r); c.line_to(0, -r + long); c.restore()
    c.set_source_rgba(.1, .05, .08, .85); c.set_line_width(wide); c.stroke()


def wheel(c):
    """最外面會轉的銅輪：長短交錯的刀片。"""
    for i in range(20):
        c.save(); c.rotate(i * TAU / 20)
        far = 46 if i % 4 == 0 else 41 if i % 2 == 0 else 38.5
        half = 3.4 if i % 4 == 0 else 2.4
        brass(c); poly(c, [(0, -far), (half, -36), (half * .7, -32), (-half * .7, -32), (-half, -36)]); edge(c, 1.5)
        c.set_source_rgba(.12, .05, .08, .55); poly(c, [(0, -far + 1.6), (half * .8, -36), (0, -33)]); c.fill()
        c.restore()
    brass(c); ring(c, 0, 0, 36.5); ring(c, 0, 0, 33.4, True); edge(c, 1.2)
    engrave(c, 36, 60, 1.8, .7)


def lamp(c):
    """燈座：兩圈銅、暗的玻璃，下面是燈頭。"""
    brass(c); ring(c, 0, 0, 33); ring(c, 0, 0, 25, True); edge(c, 1.6)
    c.set_source_rgba(.1, .05, .08, .8); c.set_line_width(.9); ring(c, 0, 0, 31); ring(c, 0, 0, 27.2); c.stroke()
    engrave(c, 30.4, 40, 2.6, .7)
    c.set_source_rgba(1, .95, .76, .9); c.set_line_width(1.1); c.arc(0, 0, 32, math.radians(200), math.radians(290)); c.stroke()
    night = cairo.RadialGradient(0, 8, 2, 0, 0, 25)
    for at, rgb in [(0, (.42, .17, .1)), (.55, (.17, .07, .1)), (1, (.05, .025, .07))]:
        night.add_color_stop_rgb(at, *rgb)
    c.set_source(night); ring(c, 0, 0, 24.4); c.fill()
    c.save(); ring(c, 0, 0, 24.4); c.clip()
    brass(c, 14, 26); poly(c, [(-11, 25), (-8.5, 18), (8.5, 18), (11, 25)]); edge(c, 1.4)
    brass(c, 12, 20); poly(c, [(-6.4, 18), (-5, 14.6), (5, 14.6), (6.4, 18)]); edge(c, 1.4)
    c.restore()


def tongue(c, x, base, high, wide, lean, sway, phase, size):
    """一條火舌：下面胖、上面尖，越往上搖越大。size 是由外往內第幾層的粗細。"""
    left, right = [], []
    for i in range(33):
        t = i / 32
        mid = x + lean * t * t + sway * math.sin(phase + t * 3.4) * t
        half = wide * size * (1 - t) ** .85 * (t + .06) ** .42 * 1.55
        y = base - high * (.35 + .65 * size) * t
        left.append((mid - half, y)); right.append((mid + half, y))
    poly(c, left + right[::-1])


def flame(c, phase):
    tongues = [(-7.5, 15, 17, 4.6, -4, 2.4, phase + 2.1), (7.5, 15, 19, 4.8, 4, 2.4, phase + 4.0),
               (-3.6, 15, 26, 6, -3, 3, phase + 1.0), (4, 15, 28, 6, 2.5, 3, phase + 3.1), (0, 15.4, 35, 8.2, 0, 3.2, phase)]
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    for line in tongues:
        tongue(c, *line, 1); c.set_source_rgb(.09, .03, .05); c.set_line_width(2.4); c.stroke()
    for size, rgb in [(1, (.70, .17, .09)), (.8, (.93, .39, .12)), (.58, (1, .66, .22)), (.36, (1, .9, .55)), (.2, (1, .99, .9))]:
        for i, line in enumerate(tongues):
            if size < .5 and i < 2:
                continue
            c.set_source_rgb(*rgb); tongue(c, *line, size); c.fill()
    c.set_source_rgba(.25, .45, .95, .75); c.move_to(-7, 15); c.curve_to(-5, 10.5, 5, 10.5, 7, 15); c.curve_to(4, 13, -4, 13, -7, 15); c.fill()
    for i, (x, speed) in enumerate([(-9, 0), (8, .37), (2, .68)]):
        up = (phase / TAU + speed) % 1
        size = 1.3 * (1 - up); y = 2 - up * 22; x += math.sin(phase + i) * 2
        if x * x + y * y < 500:
            c.set_source_rgb(1, .72, .3); poly(c, [(x, y - size * 1.5), (x + size, y), (x, y + size * 1.5), (x - size, y)]); c.fill()


def glass(c):
    """玻璃罩：兩條細鐵架和反光，畫在火焰前面。"""
    ring(c, 0, 0, 24.6); c.clip()
    for side in (-1, 1):
        c.move_to(side * 11, 26); c.curve_to(side * 19, 8, side * 17, -10, side * 7, -26)
        c.set_source_rgb(.06, .03, .07); c.set_line_width(2.4); c.stroke_preserve()
        c.set_source_rgb(.62, .42, .2); c.set_line_width(1); c.stroke()
    c.set_source_rgba(.86, .93, 1, .34); c.move_to(-21, -8); c.curve_to(-17, -19, -9, -22, -3, -23); c.curve_to(-10, -18, -14, -12, -16, -4); c.close_path(); c.fill()
    c.set_source_rgba(.6, .75, 1, .22); c.arc(0, 0, 22.6, math.radians(15), math.radians(70)); c.set_line_width(1.6); c.stroke()


def make_heart():
    global FINE
    FINE = 4
    parts = [wheel, lamp, glass] + [lambda c, i=i: flame(c, i * TAU / 8) for i in range(8)]
    sheet = paper(CELL * 6, CELL * 2); c = cairo.Context(sheet)
    for i, part in enumerate(parts):
        c.save(); c.translate(i % 6 * CELL + CELL / 2, i // 6 * CELL + CELL / 2); c.set_line_join(cairo.LINE_JOIN_ROUND)
        part(c); c.restore()
    sheet.write_to_png(str(OUT.with_name("talent_heart.png")))


def main():
    sheet = paper(CELL * ACROSS, CELL * math.ceil(len(NAMES) / ACROSS))
    c = cairo.Context(sheet)
    for i, name in enumerate(NAMES):
        kind = int(name[-1]) if name[-1].isdigit() else 0
        cell = (seat(kind) if name.startswith("seat") else fill(kind) if name.startswith("fill")
                else gem() if name == "gem" else glow() if name == "glow" else glyph(globals()[name]))
        c.set_source_surface(cell, i % ACROSS * CELL, i // ACROSS * CELL); c.paint()
    sheet.write_to_png(str(OUT))
    make_heart()
    print(f"{len(NAMES)} 格")


if __name__ == "__main__":
    main()
