"""技能用的小圖：會翻滾的牙齒（3D 轉像素）和技能列圖示。執行：python3 skills.py"""
import math, os
import numpy as np
from PIL import Image, ImageFilter
import cairocffi as cairo

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../art/skills')


def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def capsule(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    h = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - h[..., None] * d, axis=-1) - (ra + (rb - ra) * h)


def tooth(p):
    """臼齒：四個牙尖加兩條牙根，z 朝上。單位是像素。"""
    crown = np.linalg.norm(p / np.array([3.5, 3.1, 2.9]), axis=-1) * 3.0 - 3.0
    for x in (-1.7, 1.7):
        for y in (-1.4, 1.4):
            crown = smin(crown, np.linalg.norm(p - [x, y, 1.9], axis=-1) - 1.45, .7)
    crown = -smin(-crown, np.linalg.norm(p - [0, 0, 4.4], axis=-1) - 2.0, .6)
    roots = np.minimum(capsule(p, (-1.6, 0, -1.2), (-2.3, .2, -5.8), 1.7, .55),
                       capsule(p, (1.6, 0, -1.2), (2.2, -.2, -5.8), 1.7, .55))
    return smin(crown, roots, .9)


def spin(a):
    c, s = math.cos(a), math.sin(a)
    r = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    t = .55
    tilt = np.array([[math.cos(t), -math.sin(t), 0], [math.sin(t), math.cos(t), 0], [0, 0, 1]])
    return tilt @ r


def view(shape, w, h, ss, foot, scale=1.0, steps=70, span=60.0):
    """正面投影。回傳每個取樣點的位置、法線和有沒有打中。foot 是腳底離圖底幾像素。"""
    x = ((np.arange(w * ss) + .5) / ss - w / 2) / scale
    z = (h - foot - (np.arange(h * ss) + .5) / ss) / scale
    x, z = np.meshgrid(x, z)
    # 鏡頭往下看 30 度，和場景同一個角度。
    look = np.array([0, math.cos(.5236), -math.sin(.5236)])
    up = np.array([0, math.sin(.5236), math.cos(.5236)])
    p = x[..., None] * np.array([1, 0, 0]) + z[..., None] * up - look * span / 2
    t = np.zeros_like(x)
    for _ in range(steps):
        t += np.clip(shape(p + t[..., None] * look), -.5, 6) * .8
    q = p + t[..., None] * look
    hit = np.abs(shape(q)) < .08
    e = .08
    g = np.stack([shape(q + np.eye(3)[i] * e) - shape(q - np.eye(3)[i] * e) for i in range(3)], -1)
    g /= np.linalg.norm(g, axis=-1, keepdims=True) + 1e-9
    return q, g, hit, -g @ look


def shrink(col, hit, w, h, ss, outline):
    a = hit.reshape(h, ss, w, ss).mean((1, 3))
    m = hit[..., None]
    c = (np.clip(col, 0, 255) * m).reshape(h, ss, w, ss, 3).sum((1, 3))
    c /= np.maximum(m.reshape(h, ss, w, ss, 1).sum((1, 3)), 1)
    out = np.zeros((h, w, 4), np.uint8)
    solid = a > .42
    out[solid] = np.concatenate([c[solid], np.full((solid.sum(), 1), 255)], -1)
    pad = np.pad(solid, 1)
    ring = (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]) & ~solid
    out[ring] = outline
    return Image.fromarray(out)


KEY = np.array([-.5, -.6, .62]) / np.linalg.norm([-.5, -.6, .62])


def ivory(q, g, face, high):
    """牙的顏色：頂端象牙白，往牙根變黃，背光偏紫。"""
    lam = np.clip(g @ KEY, 0, 1)[..., None]
    root = np.clip((high - q[..., 2]) / high, 0, 1)[..., None]
    base = np.array([255, 250, 234]) * (1 - root) + np.array([214, 172, 132]) * root
    col = base * (np.array([.40, .30, .62]) * (1 - lam) + lam * np.array([1.06, 1.0, .95]))
    rim = np.clip((.5 - face) / .5, 0, 1)[..., None] ** 2
    return col + rim * np.array([90, 40, 170])


def fang(p):
    """巨牙：下寬上尖、微微往內彎，尖端朝上。"""
    z = np.clip(p[..., 2], 0, 34)
    k = z / 34
    q = p - np.stack([0 * k, 5.0 * k * k, 0 * k], -1)
    r = 6.6 * (1 - k ** 1.5) * (1 + .16 * np.exp(-((k - .16) / .12) ** 2)) + .35
    ang = np.arctan2(q[..., 1], q[..., 0])
    r = r * (1 - .05 * np.cos(ang * 5))
    side = np.hypot(q[..., 0], q[..., 1] * 1.12) - r
    return np.maximum(side * .75, np.abs(p[..., 2] - 17) - 17)


def molar(p):
    """巨大臼齒：四個牙尖。"""
    d = np.linalg.norm((p - [0, 0, 12]) / np.array([9.4, 7.6, 13.0]), axis=-1) * 9 - 9
    for x in (-4.6, 4.6):
        for y in (-3.4, 3.4):
            d = smin(d, np.linalg.norm((p - [x, y, 21]) / np.array([1, 1, 1.5]), axis=-1) - 3.6, 2.0)
    d = -smin(-d, np.linalg.norm(p - [0, 0, 29], axis=-1) - 5.4, 1.6)
    return np.maximum(d * .7, -p[..., 2])


def render_big(shape, high, w=28, h=44, ss=4):
    q, g, hit, face = view(shape, w, h, ss, 4)
    return shrink(ivory(q, g, face, high), hit, w, h, ss, (58, 26, 92, 255))


def render_tooth(turn, cell=24, ss=5):
    m = spin(turn)
    q, g, hit, face = view(lambda p: tooth(p @ m) , cell, cell, ss, cell / 2, 1.45, 48, 24)
    local = q @ m
    col = ivory(np.stack([q[..., 0], q[..., 1], local[..., 2] + 6], -1), g, face, 9.0)
    decay = np.linalg.norm(local - [1.6, -1.6, 2.6], axis=-1) < 1.2
    col = np.where(decay[..., None], np.array([110, 72, 92]), col)
    return shrink(col, hit, cell, cell, ss, (58, 26, 92, 255))


def bend(start, lengths, angles, spread):
    """一根手指：從指根開始，每一節多彎一點。角度 0 朝上，正的往鏡頭彎。"""
    pts = [np.array(start, float)]
    total = 0.0
    for size, a in zip(lengths, angles):
        total += a
        way = np.array([math.sin(spread), -math.sin(total), math.cos(total) * math.cos(spread)])
        pts.append(pts[-1] + way / np.linalg.norm(way) * size)
    return pts


def hand(k):
    """從黑影裡伸出來的手。k 是 0 到 1 的循環：張開、抓、再張開。"""
    grab = .5 - .5 * math.cos(k * math.tau)
    sway = math.sin(k * math.tau) * 2.6
    wrist = np.array([sway, 0, 25.0])
    palm = wrist + [sway * .35, -1.0 - grab, 7.5]
    fingers = []
    for i, (x, size) in enumerate(((-5.2, .86), (-1.9, 1.05), (1.7, 1.0), (4.9, .8))):
        late = np.clip(grab * 1.35 - .1 * i, 0, 1)
        fingers.append(bend(palm + [x, 0, 4.5], [7.6 * size, 7.0 * size, 7.4 * size],
                            [-.35 + .75 * late, .15 + .75 * late, .25 + .6 * late], x * .1 * (1.25 - late * .7)))
    fingers.append(bend(palm + [6.0, -1, -2.5], [6.4, 6.6], [.1 + .8 * grab, .2 + .5 * grab], 1.0 - .35 * grab))

    def shape(p):
        arm = smin(capsule(p, (0, 0, -6), (sway * .4, .6, 13), 6.0, 3.5), capsule(p, (sway * .4, .6, 13), wrist, 3.5, 3.0), 2.0)
        d = smin(arm, np.linalg.norm((p - palm) / np.array([6.6, 3.5, 6.6]), axis=-1) * 4 - 4, 2.2)
        for f in fingers:
            n = len(f) - 1
            one = None
            for j in range(n):
                r0, r1 = 2.0 - 1.75 * j / n, 2.0 - 1.75 * (j + 1) / n
                c = capsule(p, f[j], f[j + 1], r0 + .15 * (j > 0), r1)
                one = c if one is None else np.minimum(one, c)
            d = smin(d, one, 1.3)
        return d
    return shape


def render_hand(k, w=48, h=64, ss=4):
    q, g, hit, face = view(hand(k), w, h, ss, 7, 1.0, 80, 70)
    lam = np.clip(g @ KEY, 0, 1)[..., None]
    col = np.array([20, 9, 36]) + lam * np.array([46, 24, 84])
    rim = np.clip((.62 - face) / .62, 0, 1)[..., None]
    col = col + rim ** 1.6 * np.array([150, 78, 240])
    # 發亮的裂紋，沿著手臂往上爬。
    vein = np.abs(np.sin(q[..., 2] * .42 + np.sin(q[..., 0] * 1.1) * 1.5 + q[..., 1] * .6 - k * math.tau))
    vein = (vein < .13) & (face > .35)
    col = np.where(vein[..., None], np.array([196, 118, 255]), col)
    # 腳底融進黑影。
    low = np.clip(q[..., 2] / 9, 0, 1)[..., None]
    return shrink(col * (.25 + .75 * low), hit, w, h, ss, (112, 52, 206, 255))


def shoe(p):
    """一隻紅皮鞋，鞋尖朝 +x，中心在鞋腰。"""
    d = smin(capsule(p, (-4.6, 0, 0), (.6, 0, -.3), 2.9, 2.9), capsule(p, (.6, 0, -.6), (5.4, 0, -1.1), 2.9, 2.5), 1.6)
    d = smin(d, capsule(p, (-4.6, 0, 0), (-4.8, 0, 4.2), 2.7, 3.0), 1.2)
    d = -smin(-d, np.linalg.norm(p - [-4.8, 0, 7.6], axis=-1) - 2.9, .5)
    return np.maximum(d, -(p[..., 2] + 3.1))


def render_shoe(turn, cell=24, ss=5):
    c, s = math.cos(turn), math.sin(turn)
    m = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    q, g, hit, face = view(lambda p: shoe(p @ m), cell, cell, ss, cell / 2, 1.25, 60, 30)
    local = q @ m
    col = gloss(q, g, face, (84, 12, 26), (190, 46, 60), (255, 190, 180), 22, 150)
    col = np.where((local[..., 2] < -2.3)[..., None], np.array([40, 28, 34]), col)
    lace = (np.abs(((local[..., 0] + 20) % 1.9) - .95) < .33) & (local[..., 0] > -2.2) & (local[..., 0] < 3) & (local[..., 2] > 1.1)
    col = np.where(lace[..., None], np.array([244, 232, 204]), col)
    return shrink(col, hit, cell, cell, ss, (44, 12, 30, 255))


def gloss(q, g, face, deep, mid, light, power=26, shine=170):
    """濕亮的表面：嘴唇和愛心用。"""
    lam = np.clip(g @ KEY, 0, 1)[..., None]
    col = np.array(deep) * (1 - lam) + np.array(mid) * lam
    half = KEY + np.array([0, -math.cos(.5236), math.sin(.5236)])
    half /= np.linalg.norm(half)
    spec = np.clip(g @ half, 0, 1)[..., None]
    col = col + spec ** power * shine + spec ** 5 * np.array(light) * .22
    rim = np.clip((.55 - face) / .55, 0, 1)[..., None]
    return col + rim ** 2 * np.array([150, 60, 150])


def chain(p, pts, radii):
    d = None
    for i in range(len(pts) - 1):
        c = capsule(p, pts[i], pts[i + 1], radii[i], radii[i + 1])
        d = c if d is None else smin(d, c, 1.4)
    return d


def render_lips(k, w=48, h=36, ss=5, size=1.18):
    """說話的嘴。k 是 0 到 1 的循環。"""
    o = 1.2 + 4.2 * (.5 - .5 * math.cos(k * math.tau)) * (.7 + .3 * math.cos(k * math.tau * 2))
    n = 1 - .10 * o / 5
    def upper(p):
        return chain(p, [(-17 * n, 0, .4), (-7.5, -2.2, 4.4 + o * .55), (0, -2.6, 2.9 + o * .55), (7.5, -2.2, 4.4 + o * .55), (17 * n, 0, .4)], [.6, 3.1, 2.3, 3.1, .6])
    def lower(p):
        return chain(p, [(-17 * n, 0, .4), (-6.5, -2.6, -4.2 - o * .7), (6.5, -2.6, -4.2 - o * .7), (17 * n, 0, .4)], [.6, 4.0, 4.0, .6])
    def inside(p):
        return np.linalg.norm(p / np.array([13.5 * n, 2.2, 2.2 + o]), axis=-1) * 2.2 - 2.2
    def row(p):
        d = np.abs(p - np.array([0, -.6, 2.6 + o * .35])) - np.array([9.5, 1.0, 1.5])
        return np.linalg.norm(np.maximum(d, 0), axis=-1) - .5
    def shape(p):
        return np.minimum(np.minimum(upper(p), lower(p)), np.minimum(inside(p), row(p)))
    q, g, hit, face = view(shape, w, h, ss, h / 2, size, 70, 50)
    col = gloss(q, g, face, (92, 8, 46), (236, 46, 104), (255, 190, 210))
    dark = np.minimum(upper(q), lower(q)) > .12
    white = dark & (row(q) < .12)
    col = np.where(dark[..., None], np.array([36, 4, 26]), col)
    gap = np.abs(((q[..., 0] + 20) % 3.6) - 1.8) > 1.55
    col = np.where((white & ~gap)[..., None], np.array([255, 246, 236]), col)
    return shrink(col, hit, w, h, ss, (74, 6, 48, 255))


def heart(p):
    left = capsule(p, (0, 0, -9.5), (-4.9, 0, 3.6), .9, 6.4)
    right = capsule(p, (0, 0, -9.5), (4.9, 0, 3.6), .9, 6.4)
    d = smin(left, right, 1.6)
    return np.maximum(d, np.abs(p[..., 1]) - 4.6) * .8


def render_heart(turn, cell=32, ss=5):
    c, s = math.cos(turn), math.sin(turn)
    m = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    q, g, hit, face = view(lambda p: heart(p @ m), cell, cell, ss, cell / 2 - 1, 1.12, 60, 44)
    return shrink(gloss(q, g, face, (116, 10, 62), (255, 66, 128), (255, 200, 220), 18, 190), hit, cell, cell, ss, (84, 8, 56, 255))


S = 24
K = 16


def canvas(top, bottom):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, S * K, S * K)
    c = cairo.Context(surface); c.scale(K, K)
    g = cairo.RadialGradient(12, 11, 1, 12, 12, 17)
    g.add_color_stop_rgb(0, *top); g.add_color_stop_rgb(1, *bottom)
    c.set_source(g); c.paint()
    return surface, c


def finish(surface):
    im = Image.frombuffer('RGBA', (S * K, S * K), bytes(surface.get_data()), 'raw', 'BGRA', 0, 1)
    im = im.resize((S, S), Image.BOX).filter(ImageFilter.UnsharpMask(.7, 70, 0)).convert('RGB')
    a = np.array(im)
    f = np.array([26, 18, 40]); e = np.array([118, 96, 150])
    a[0], a[-1], a[:, 0], a[:, -1] = f, f, f, f
    a[1, 1:-1] = a[1, 1:-1] * .4 + e * .6; a[1:-1, 1] = a[1:-1, 1] * .5 + e * .5
    a[-2, 1:-1] = a[-2, 1:-1] * .5; a[1:-1, -2] = a[1:-1, -2] * .6
    return Image.fromarray(a)


def poly(c, pts, color, alpha=1.0):
    c.move_to(*pts[0])
    for q in pts[1:]:
        c.line_to(*q)
    c.close_path(); c.set_source_rgba(*color, alpha); c.fill()


def icon_lantern():
    s, c = canvas((.42, .20, .10), (.08, .04, .12))
    for r, a, w in ((10.2, .35, 3.4), (9.6, .75, 2.0), (9.2, 1, .9)):
        c.set_line_width(w); c.set_line_cap(cairo.LINE_CAP_ROUND)
        c.arc(8, 15.5, r, -1.75, .35); c.set_source_rgba(1, .62 + .3 * (w < 1), .25 + .5 * (w < 1), a); c.stroke()
    c.set_source_rgb(.16, .09, .08); c.rectangle(4.6, 9.6, 8.2, 10.4); c.fill()
    g = cairo.RadialGradient(8.7, 15, .4, 8.7, 15, 5)
    g.add_color_stop_rgb(0, 1, 1, .82); g.add_color_stop_rgb(.5, 1, .76, .32); g.add_color_stop_rgb(1, .85, .4, .12)
    c.set_source(g); c.rectangle(5.8, 11.4, 5.8, 7.2); c.fill()
    c.set_source_rgb(.16, .09, .08); c.rectangle(8.3, 11.2, .8, 7.4); c.fill()
    poly(c, [(4.2, 10.2), (8.7, 6.8), (13.2, 10.2)], (.72, .47, .24))
    c.set_source_rgb(.72, .47, .24); c.rectangle(4.2, 19, 9, 1.6); c.fill()
    c.set_line_width(.9); c.arc(8.7, 6, 1.7, math.pi, 0); c.stroke()
    return finish(s)


def icon_tooth(c, x, y, a, k, dim):
    c.save(); c.translate(x, y); c.rotate(a); c.scale(k, k)
    for grow, col in ((.55, (.10, .04, .18)), (0, (1 * dim, .96 * dim, .86 * dim))):
        c.set_source_rgb(*col)
        c.move_to(-2.6, -2.2); c.curve_to(-2.4, -3.6, -.8, -3.3, 0, -2.5); c.curve_to(.8, -3.3, 2.4, -3.6, 2.6, -2.2)
        c.curve_to(3, .2, 2, 1, 1.9, 4.4); c.curve_to(1.5, 5, .9, 3, .1, 1.2)
        c.curve_to(-.7, 3, -1.4, 5, -1.9, 4.4); c.curve_to(-2, 1, -3, .2, -2.6, -2.2); c.close_path()
        if grow:
            c.set_line_width(grow * 2); c.stroke_preserve()
        c.fill()
    c.set_source_rgba(.52, .36, .62, .55); c.move_to(1.1, -2.4); c.curve_to(2.4, -1, 1.6, 1, 1.6, 3.8)
    c.curve_to(2.6, 1, 3, -.6, 2.3, -2.4); c.fill()
    c.restore()


def icon_teeth():
    s, c = canvas((.36, .20, .55), (.07, .04, .14))
    for a in (-1.35, -.8, -.25):
        g = cairo.LinearGradient(3, 21, 3 + 17 * math.cos(a), 21 + 17 * math.sin(a))
        g.add_color_stop_rgba(0, .6, .4, 1, 0); g.add_color_stop_rgba(1, .8, .62, 1, .75)
        c.set_source(g); c.set_line_width(2.2); c.move_to(3, 21); c.line_to(3 + 14 * math.cos(a), 21 + 14 * math.sin(a)); c.stroke()
    icon_tooth(c, 7, 7, -.5, 1.0, .9)
    icon_tooth(c, 17.2, 17.4, 1.9, 1.0, .9)
    icon_tooth(c, 14.8, 9.2, .7, 1.35, 1)
    return finish(s)


def icon_shadow():
    s, c = canvas((.42, .24, .66), (.10, .05, .20))
    c.save(); c.translate(12, 18); c.scale(1, .42)
    for r, col in ((10.6, (.68, .38, 1)), (9.7, (.05, .02, .09))):
        c.arc(0, 0, r, 0, 7); c.set_source_rgb(*col); c.fill()
    c.restore()
    def hand(off, col):
        c.set_source_rgb(*col); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
        c.set_line_width(4.4 + off); c.move_to(12, 19); c.curve_to(10.6, 16, 12.6, 14.6, 12, 11.6); c.stroke()
        for x, y, x2, y2, w in ((10.4, 11, 6.4, 8, 1.7), (11, 10, 8.8, 3.6, 1.8), (12.2, 9.6, 12.8, 2.6, 1.8), (13.3, 10.2, 16.6, 4.4, 1.7), (13.6, 12.2, 18, 9.8, 1.6)):
            c.set_line_width(w + off); c.move_to(12, 12.4); c.line_to(x, y); c.line_to(x2, y2); c.stroke()
    hand(1.5, (.68, .38, 1)); hand(0, (.05, .02, .09))
    c.set_source_rgba(.68, .38, 1, .8); c.set_line_width(.6)
    c.save(); c.translate(12, 18.2); c.scale(1, .42); c.arc(0, 0, 6, .3, 2.6); c.stroke(); c.restore()
    return finish(s)


def icon_chase():
    s, c = canvas((.40, .16, .46), (.08, .03, .14))
    def body(x, y, col, a):
        c.set_source_rgba(*col, a); c.arc(x, y, 2.9, 0, 7); c.fill()
        poly(c, [(x - 2, y + 2), (x + 2.2, y + 2), (x + 4.2, y + 12), (x - 4.4, y + 12)], col, a)
    body(5.6, 8.6, (.55, .32, .9), .35); body(8.2, 8.2, (.62, .38, .95), .5)
    body(11.4, 7.6, (.05, .02, .09), 1)
    c.set_source_rgb(1, .85, 1); c.rectangle(11.8, 6.8, 1.1, .9); c.fill()
    for w, col in ((3.4, (.72, .35, 1)), (1.5, (1, .95, 1))):
        c.set_source_rgb(*col)
        c.move_to(22, 2.6); c.curve_to(19.5 + w * .35, 9 + w, 15 + w * .4, 15 + w * .5, 7, 20.6)
        c.curve_to(14 - w * .5, 14 - w * .4, 18 - w * .4, 9 - w * .4, 22, 2.6); c.fill()
    return finish(s)


def icon_whisper():
    s, c = canvas((.62, .14, .36), (.16, .03, .14))
    for r, a in ((9.4, .35), (6.9, .6)):
        c.set_line_width(1.2); c.set_source_rgba(1, .62, .82, a); c.arc(9.5, 13, r + 3, -1.05, .75); c.stroke()
    def lips(grow, up, low):
        c.move_to(1.8 - grow, 13); c.curve_to(4.5, 8.4 - grow, 7.4, 7.2 - grow, 9.5, 9.6 - grow)
        c.curve_to(11.6, 7.2 - grow, 14.5, 8.4 - grow, 17.2 + grow, 13)
        c.curve_to(14.5, 14.1 - up, 12, 12.2 - up, 9.5, 12.9 - up); c.curve_to(7, 12.2 - up, 4.5, 14.1 - up, 1.8 - grow, 13); c.close_path()
        c.new_sub_path(); c.move_to(1.8 - grow, 13); c.curve_to(4.5, 14.6 + low, 14.5, 14.6 + low, 17.2 + grow, 13)
        c.curve_to(14.4, 20.4 + grow, 4.6, 20.4 + grow, 1.8 - grow, 13); c.close_path()
    c.set_source_rgb(.14, .01, .10); c.move_to(1.8, 13); c.curve_to(5, 9, 14, 9, 17.2, 13); c.curve_to(14, 18, 5, 18, 1.8, 13); c.fill()
    lips(1.0, 0, 0); c.set_source_rgb(.14, .01, .10); c.fill()
    lips(0, 0, 0)
    g = cairo.LinearGradient(0, 7, 0, 20); g.add_color_stop_rgb(0, 1, .38, .58); g.add_color_stop_rgb(1, .72, .06, .30)
    c.set_source(g); c.fill()
    c.set_source_rgba(1, .9, .95, .9); c.set_line_width(1.1); c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.move_to(7.2, 17.3); c.line_to(10.6, 17.5); c.stroke(); c.move_to(5.4, 10.4); c.line_to(6.8, 9.6); c.stroke()
    c.set_source_rgb(1, .72, .86)
    c.move_to(19.2, 8.6); c.curve_to(15.6, 5.8, 17.2, 2.8, 19.2, 4.8); c.curve_to(21.2, 2.8, 22.8, 5.8, 19.2, 8.6); c.fill()
    return finish(s)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    def strip(name, frames):
        w, h = frames[0].size
        im = Image.new('RGBA', (w * len(frames), h))
        for i, f in enumerate(frames):
            im.paste(f, (i * w, 0))
        im.save(f'{OUT}/{name}.png')
    strip('tooth', [render_tooth(i * math.tau / 8) for i in range(8)])
    strip('jaw', [render_big(fang, 34), render_big(molar, 24)])
    strip('hand', [render_hand(i / 10) for i in range(10)])
    strip('shoe', [render_shoe(i * math.tau / 8) for i in range(8)])
    strip('lips', [render_lips(i / 8) for i in range(8)])
    strip('lips_big', [render_lips(i / 8, 84, 62, 4, 2.1) for i in range(8)])
    strip('heart', [render_heart(.62 * math.sin(i * math.tau / 8)) for i in range(8)])
    icons = Image.new('RGB', (S * 5, S))
    for i, f in enumerate((icon_lantern, icon_teeth, icon_shadow, icon_chase, icon_whisper)):
        icons.paste(f(), (i * S, 0))
    icons.save(OUT + '/icons.png')
