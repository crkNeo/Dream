"""裝備圖示，和穿上夜班鞋的主角。執行：python3 gear.py

主角不重新烤：靴子每個像素都是「原色 × 亮度」，照同樣的亮度換成別的顏色就好，朝向圖共用。
"""
import math
import os

import numpy as np
from PIL import Image

from skills import OUT, S, cairo, canvas, finish, icon_bulb, poly

FIGURES = os.path.join(OUT, '../figures')
INK = (.08, .05, .11)


def line(c, pts, wide, color):
    c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_width(wide); c.set_source_rgb(*color); c.move_to(*pts[0])
    for p in pts[1:]:
        c.line_to(*p) if len(p) == 2 else c.curve_to(*p)
    c.stroke()


def wick():
    s, c = canvas((.50, .28, .10), (.10, .05, .10))
    line(c, [(12, 21), (10, 18, 14, 16, 12, 12.6)], 4.2, INK); line(c, [(12, 21), (10, 18, 14, 16, 12, 12.6)], 2.4, (.93, .86, .70))
    for k, col in ((1, (1, .45, .12)), (.68, (1, .78, .30)), (.36, (1, .98, .82))):
        c.save(); c.translate(12, 12.8); c.scale(k, k)
        c.move_to(0, -10); c.curve_to(5.4, -4.6, 4.6, .4, 0, .6); c.curve_to(-4.6, .4, -4.4, -3.6, 0, -10)
        c.set_source_rgb(*col); c.fill(); c.restore()
    return finish(s)


def pin():
    s, c = canvas((.20, .36, .42), (.05, .07, .14))
    shape = [(18, 6.4), (6.4, 15), (3.6, 17.4, 6.4, 21, 9.4, 18.8), (19.6, 10.4)]
    line(c, shape, 3.6, INK); line(c, shape, 1.7, (.80, .86, .92))
    c.arc(18.4, 7.8, 3.7, 0, 7); c.set_source_rgb(*INK); c.fill()
    c.arc(18.4, 7.8, 2.8, 0, 7); c.set_source_rgb(.93, .72, .32); c.fill()
    return finish(s)


def lace():
    s, c = canvas((.34, .30, .46), (.07, .05, .13))
    for wide, col in ((3.8, INK), (2, (.95, .90, .80))):
        for x in (-1, 1):
            line(c, [(12, 11), (12 + x * 4, 2.5, 12 + x * 11, 6, 12, 11)], wide, col)
            line(c, [(12, 11), (12 + x * 1, 15, 12 + x * 6, 16, 12 + x * 5, 21)], wide, col)
    c.arc(12, 11, 2, 0, 7); c.set_source_rgb(.72, .64, .56); c.fill()
    return finish(s)


def ring():
    s, c = canvas((.28, .24, .50), (.06, .04, .14))
    for wide, col in ((5, INK), (3, (.92, .70, .30)), (1, (1, .93, .66))):
        c.set_line_width(wide); c.set_source_rgb(*col); c.arc(12, 14.8, 5.8, 0, 7); c.stroke()
    poly(c, [(12, 2), (17, 6), (12, 11.4), (7, 6)], INK); poly(c, [(12, 3.2), (15.8, 6), (12, 10.2), (8.2, 6)], (.46, .92, .86))
    poly(c, [(12, 3.2), (12, 6), (8.2, 6)], (.86, 1, .97))
    return finish(s)


def stub():
    s, c = canvas((.42, .26, .20), (.10, .05, .10))
    c.translate(12, 12); c.rotate(-.32)
    c.rectangle(-9, -5.4, 18, 10.8); c.set_source_rgb(*INK); c.fill()
    c.rectangle(-8, -4.4, 16, 8.8); c.set_source_rgb(.96, .82, .56); c.fill()
    for y in (-3.2, -1, 1.2, 3.4):
        c.arc(8, y, 1.1, 0, 7); c.set_source_rgb(*INK); c.fill()
    c.set_source_rgb(.55, .34, .30)
    for y, w in ((-2.8, 7), (-.4, 9), (2, 5)):
        c.rectangle(-6, y, w, 1.2); c.fill()
    return finish(s)


def dead_bulb():
    s, c = canvas((.36, .20, .55), (.07, .04, .14)); icon_bulb(c, 12, 10.8, .25, 2.2, .55)
    return finish(s)


def torch():
    """傳奇：金色底。光很小一圈，不太亮。"""
    s, c = canvas((.62, .40, .12), (.16, .05, .10)); c.save(); c.translate(11, 13); c.rotate(-.62)
    c.move_to(5, -4); c.line_to(13, -7.5); c.line_to(13, 7.5); c.line_to(5, 4); c.close_path(); c.set_source_rgba(1, .90, .50, .42); c.fill()
    for grow, col in ((1.5, INK), (0, (.36, .44, .52))):
        c.rectangle(-10 - grow, -2.7 - grow, 12 + 2 * grow, 5.4 + 2 * grow); c.set_source_rgb(*col); c.fill()
        c.move_to(1 - grow * .4, -2.9 - grow); c.line_to(6 + grow, -4.9 - grow); c.line_to(6 + grow, 4.9 + grow); c.line_to(1 - grow * .4, 2.9 + grow); c.close_path()
        c.set_source_rgb(*(col if grow else (.62, .70, .76))); c.fill()
    c.rectangle(5, -4.4, 1.6, 8.8); c.set_source_rgb(1, .93, .62); c.fill()
    c.rectangle(-9.6, -2.3, 10.6, 1.3); c.set_source_rgb(.60, .70, .78); c.fill()
    c.rectangle(-4.4, -2.9, 3, 1.9); c.set_source_rgb(.86, .24, .26); c.fill(); c.restore()
    return finish(s)


def umbrella():
    s, c = canvas((.34, .30, .62), (.08, .05, .18)); c.save(); c.translate(12, 12); c.rotate(.42)
    for wide, col in ((3.4, INK), (1.6, (.62, .40, .24))): line(c, [(0, -6), (0, 8), (0, 11, 4, 11, 4, 8)], wide, col)
    for grow, col in ((1.4, INK), (0, (.98, .78, .22))):
        g = 9.4 + grow
        c.move_to(-g, .6 + grow); c.curve_to(-g, -11 - grow, g, -11 - grow, g, .6 + grow)
        for x in (4.7, 0, -4.7, -9.4): c.curve_to(x + 3.6, -1.6 + grow, x + 1.2, -1.6 + grow, x if x > -9 else -g, .6 + grow)
        c.close_path(); c.set_source_rgb(*col); c.fill()
    for x in (-4.7, 0, 4.7): line(c, [(0, -8), (x * .7, -6, x, -3, x, 0)], .8, (.80, .54, .12))
    line(c, [(0, -8.4), (0, -10.6)], 1.8, INK); c.restore()
    return finish(s)


def uncut():
    """傳奇：金色底。四個角都在，一個洞也沒有。"""
    s, c = canvas((.20, .46, .44), (.05, .08, .16)); c.translate(12, 12)
    for grow, col in ((3.4, (1, .86, .45)), (2.4, (.30, .56, .50))): c.save(); c.rotate(.30); c.rectangle(-8 - grow, -4.6 - grow, 16 + 2 * grow, 9.2 + 2 * grow); c.set_source_rgba(*col, .35); c.fill(); c.restore()
    c.rotate(.30)
    for grow, col in ((1.3, INK), (0, (1, .95, .80))): c.rectangle(-8.6 - grow, -5 - grow, 17.2 + 2 * grow, 10 + 2 * grow); c.set_source_rgb(*col); c.fill()
    c.rectangle(-8.6, -5, 17.2, 2.6); c.set_source_rgb(.78, .28, .24); c.fill()
    c.set_source_rgb(.44, .30, .30)
    for y, w in ((-.8, 8), (1.4, 5.4)): c.rectangle(-7, y, w, 1.2); c.fill()
    c.rectangle(3.4, -1, 3.6, 3.8); c.set_source_rgb(.22, .46, .44); c.fill()
    return finish(s)


def coat():
    s, c = canvas((.52, .36, .14), (.12, .06, .10))
    body = [(8.6, 4.4), (15.4, 4.4), (19.4, 7), (21.8, 15.4), (18.4, 16.4), (17.2, 11.4), (17.6, 21), (6.4, 21), (6.8, 11.4), (5.6, 16.4), (2.2, 15.4), (4.6, 7)]
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.move_to(*body[0]); [c.line_to(*p) for p in body[1:]]; c.close_path()
    c.set_source_rgb(*INK); c.set_line_width(2.8); c.stroke_preserve(); c.set_source_rgb(.27, .60, .40); c.fill()
    poly(c, [(8.6, 4.4), (12, 10.4), (15.4, 4.4), (13.6, 3.4), (10.4, 3.4)], (.16, .30, .26))
    poly(c, [(8.6, 4.4), (12, 10.6), (9.4, 11.6), (6.8, 6)], (.40, .76, .52)); poly(c, [(15.4, 4.4), (12, 10.6), (14.6, 11.6), (17.2, 6)], (.22, .50, .34))
    line(c, [(12, 10.8), (12, 20.4)], 1, (.14, .30, .22)); c.rectangle(10.6, 3.6, 2.8, 1.5); c.set_source_rgb(.96, .92, .82); c.fill()
    for y in (13.4, 16.6): c.arc(13.6, y, .7, 0, 7); c.set_source_rgb(.96, .86, .56); c.fill()
    return finish(s)


def night_shoes():
    s, c = canvas((.52, .24, .10), (.14, .04, .08))
    def shoe(x, y, k):
        c.save(); c.translate(x, y); c.scale(k, k)
        body = [(-7, -5), (-2, -5), (1.4, -1.4), (6.4, .4), (7.4, 3.4), (-7, 3.4)]
        for grow, col in ((1.8, INK), (0, (.80, .22, .28))):
            c.move_to(*body[0]); [c.line_to(*p) for p in body[1:]]; c.close_path(); c.set_source_rgb(*col)
            if grow: c.set_line_width(grow); c.stroke_preserve()
            c.fill()
        c.rectangle(-7.2, 3, 14.8, 1.8); c.set_source_rgb(1, .95, .86); c.fill()
        for i in range(3): line(c, [(-1.4 + i * 1.7, -3.4 + i * 1.4), (-3 + i * 1.7, -1.6 + i * 1.4)], .9, (1, .95, .86))
        c.restore()
    shoe(10, 8.6, .82); shoe(12.6, 16.6, 1.08)
    return finish(s)


def lavender():
    """傳奇：一小束薰衣草，用緞帶綁著。"""
    s, c = canvas((.36, .26, .58), (.08, .05, .16)); c.set_line_cap(cairo.LINE_CAP_ROUND)
    stems = ((5.4, 5.6), (9, 3.6), (12.4, 3), (15.8, 3.8), (19, 6))
    for x, y in stems: line(c, [(12, 17), (x, y + 3)], 2.6, INK); line(c, [(12, 17), (x, y + 3)], 1.2, (.40, .62, .42))
    for x, y in stems:
        for grow, col in ((1, INK), (0, None)):
            for k in range(4):
                t = k / 4; px, py = x + (12 - x) * t * .5, y + k * 2
                for side in (-1, 1): c.arc(px + side * .9, py, 1.25 + grow, 0, 7); c.set_source_rgb(*(col or ((.80, .66, 1) if side < 0 else (.58, .42, .86)))); c.fill()
    for grow, col in ((1, INK), (0, (.36, .56, .38))): poly(c, [(10.6 - grow, 16), (13.4 + grow, 16), (16 + grow, 22 + grow * .6), (8 - grow, 22 + grow * .6)], col)
    for grow, col in ((.9, INK), (0, (.98, .86, .62))): c.rectangle(9.4 - grow, 15.2 - grow, 5.2 + 2 * grow, 2.4 + 2 * grow); c.set_source_rgb(*col); c.fill()
    return finish(s)


def slip():
    """傳奇：一張皺掉的彩券，六個號碼圈起來。"""
    s, c = canvas((.60, .24, .22), (.14, .05, .10)); c.translate(12, 12); c.rotate(-.16)
    for grow, col in ((1.3, INK), (0, (1, .95, .84))): poly(c, [(-7.4 - grow, -9.4 - grow), (7.4 + grow, -8.8 - grow), (6.8 + grow, 9.4 + grow), (-6.8 - grow, 8.8 + grow)], col)
    c.rectangle(-7, -8.8, 14, 3.4); c.set_source_rgb(.92, .32, .28); c.fill()
    for k in range(6):
        x, y = -4.2 + 4.2 * (k % 3), -2 + 4.6 * (k // 3)
        c.arc(x, y, 1.8, 0, 7); c.set_source_rgb(*((1, .78, .26) if k in (0, 4) else (.80, .74, .66))); c.fill(); c.set_source_rgb(.62, .16, .18); c.rectangle(x - .5, y - .9, 1, 1.8); c.fill()
    c.rectangle(-4.8, 6, 9.4, 1); c.set_source_rgb(.60, .44, .42); c.fill()
    return finish(s)


def spare_bulb():
    """傳奇：換到一半的燈泡，還是好的。"""
    s, c = canvas((.58, .42, .14), (.12, .06, .12))
    g = cairo.RadialGradient(12, 9, 2, 12, 9, 12); g.add_color_stop_rgba(0, 1, .92, .6, .75); g.add_color_stop_rgba(1, 1, .8, .4, 0); c.set_source(g); c.paint()
    icon_bulb(c, 12, 10.4, -.22, 2.35, 1)
    return finish(s)


def headlights():
    """第九晚的王：黑暗裡的兩盞車燈。只用在血條旁邊。"""
    s, c = canvas((.16, .16, .26), (.03, .02, .07))
    for x in (7.6, 16.4):
        g = cairo.RadialGradient(x, 12, 1, x, 12, 7.5); g.add_color_stop_rgba(0, 1, .97, .8, 1); g.add_color_stop_rgba(1, 1, .8, .4, 0); c.set_source(g); c.paint()
        c.arc(x, 12, 3.6, 0, 7); c.set_source_rgb(*INK); c.fill()
        c.arc(x, 12, 2.8, 0, 7); c.set_source_rgb(1, .98, .88); c.fill()
    c.rectangle(4, 16.6, 16, 2.2); c.set_source_rgb(*INK); c.fill(); c.rectangle(4.6, 16.9, 14.8, 1); c.set_source_rgb(.52, .56, .68); c.fill()
    return finish(s)


def handset():
    """第十晚的王：拿起來的話筒。只用在血條旁邊。"""
    s, c = canvas((.26, .22, .50), (.06, .04, .14)); c.translate(12, 12); c.rotate(-.7)
    for wide, col in ((7, INK), (4.6, (.44, .46, .78))): line(c, [(-6.4, 1.4), (-5, -4.6, 5, -4.6, 6.4, 1.4)], wide * .72, col)
    for x in (-6.6, 6.6):
        for grow, col in ((1.2, INK), (0, (.62, .64, .94))): c.rectangle(x - 2.6 - grow, .6 - grow, 5.2 + 2 * grow, 4.4 + 2 * grow); c.set_source_rgb(*col); c.fill()
    line(c, [(-4.4, -2.8), (-2, -3.9, 2, -3.9, 4.4, -2.8)], .9, (.80, .82, 1))
    return finish(s)


def show_things():
    """結局放在桌上的東西：同樣的畫法，沒有底框，大四倍。"""
    global canvas, finish
    scale, cell = 16, 96

    def canvas(*_colors):
        surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, S * scale, S * scale)
        c = cairo.Context(surface); c.scale(scale, scale)
        return surface, c

    def finish(surface):
        im = Image.frombuffer('RGBa', surface.get_size() if hasattr(surface, 'get_size') else (S * scale, S * scale), bytes(surface.get_data()), 'raw', 'BGRa', 0, 1)
        return im.convert('RGBA').resize((cell, cell), Image.LANCZOS)
    makers = (night_shoes, torch, umbrella, coat, uncut, lavender, slip, spare_bulb)
    strip = Image.new('RGBA', (cell * len(makers), cell))
    for i, f in enumerate(makers):
        strip.paste(f(), (i * cell, 0))
    os.makedirs(OUT + '/../story', exist_ok=True)
    strip.save(OUT + '/../story/things.png')


def dye(name, boot='', sole='', coat=()):
    """把主角的靴子和鞋底，或大衣的幾種布料換色，存成另一張圖。"""
    sheet = Image.open(f'{FIGURES}/hero.png').convert('RGBA')
    a = np.array(sheet).astype(int); out = a.copy()
    rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255

    def swap(old, new, allowed):
        done = np.zeros(a.shape[:2], bool)
        for step in range(3, 13):
            for dark in (1, .66):
                was = (np.clip(rgb(old) * step / 10 * 255, 0, 255).astype(int) * dark).astype(int)
                hit = (a[..., 3] == 255) & (np.abs(a[..., :3] - was).max(-1) <= 1) & allowed & ~done
                out[hit, :3] = (np.clip(rgb(new) * step / 10 * 255, 0, 255) * dark).astype(int); done |= hit
        return done

    every = np.ones(a.shape[:2], bool)
    boots = every & False
    for old, new in coat:
        boots |= swap(old, new, every)
    if boot:
        boots = swap('6e4836', boot, every)
        near = boots.copy()
        for _ in range(3):
            for axis in (0, 1):
                near = near | np.roll(near, 1, axis) | np.roll(near, -1, axis)
        swap('2a2027', sole, near)
    Image.fromarray(out.astype('uint8')).save(f'{FIGURES}/{name}.png')
    text = open(f'{FIGURES}/hero.tres', encoding='utf-8').read()
    changed = text.replace('res://art/figures/hero.png', f'res://art/figures/{name}.png')
    assert changed != text
    open(f'{FIGURES}/{name}.tres', 'w', encoding='utf-8', newline='\n').write(changed)
    print(name, boots.sum())


if __name__ == '__main__':
    # 順序就是 GearBase 的 icon，和 tools/make_gear.py 的 ICONS 一樣。
    makers = (wick, pin, lace, ring, stub, dead_bulb, night_shoes, torch, umbrella, coat, uncut, lavender, slip, spare_bulb, headlights, handset)
    icons = Image.new('RGB', (S * len(makers), S))
    for i, f in enumerate(makers):
        icons.paste(f(), (i * S, 0))
    icons.save(OUT + '/gear.png')
    show_things()
    dye('hero_night', 'd23a48', 'fff0dc')
    # 外套的內裡也換，綠色才不會和原本的青綠混在一起。
    green = (('c8995c', '3f9a62'), ('b28348', '2f744c'), ('2f6a6c', '54483c'))
    dye('hero_coat', coat=green)
    dye('hero_both', 'd23a48', 'fff0dc', green)
