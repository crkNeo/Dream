"""把使用者生的介面大圖切成遊戲用的零件。

python tools/cut_ui.py
art/ui/source/ledger.jpg  -> ledger_page.png、ledger_front.png（夾在中間的是天賦樹）
art/ui/source/badges.jpg  -> badges.png（一格 256，順序：恐懼、慾望、重複、預知、清醒）
art/ui/source/frame.jpg   -> frame.png（scripts/ui/wood_frame.gd 切成九塊用）
art/story/source/things.jpg -> art/story/things.png（一格 256，順序就是客人的順序）
"""
import cv2
import numpy as np

UI = "art/ui/"


def load(path):
    return cv2.imdecode(np.fromfile(path, np.uint8), cv2.IMREAD_COLOR)


def save(path, image):
    cv2.imencode(".png", image)[1].tofile(path)
    print(path, image.shape)


def with_alpha(image, alpha):
    return np.dstack([image, (np.clip(alpha, 0, 1) * 255).astype(np.uint8)])


def outside(image, slack):
    """從四個角往裡面倒，倒得到的就是底。"""
    tall, wide = image.shape[:2]
    mask = np.zeros((tall + 2, wide + 2), np.uint8)
    flags = 4 | cv2.FLOODFILL_MASK_ONLY | cv2.FLOODFILL_FIXED_RANGE | (255 << 8)
    for corner in ((0, 0), (wide - 1, 0), (0, tall - 1), (wide - 1, tall - 1)):
        cv2.floodFill(image.copy(), mask, corner, 0, (slack,) * 3, (slack,) * 3, flags)
    return mask[1:-1, 1:-1] > 0


def ledger():
    image = load(UI + "source/ledger.jpg")
    tall, wide = image.shape[:2]
    # 底是白的，邊緣多吃兩個像素才不會有白邊。
    bare = cv2.dilate(outside(image, 40).astype(np.uint8), np.ones((5, 5)))
    solid = cv2.GaussianBlur(1.0 - bare.astype(np.float32), (0, 0), 0.8)
    # 印在紙上的圈圈拿掉：樹會跟著鏡頭移動，圈圈由程式畫才跟得上。
    rings = np.zeros((tall, wide), np.uint8)
    for reach in (130, 184, 217, 239, 297):
        cv2.circle(rings, (858, 378), reach, 255, 9)
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    base = cv2.medianBlur(gray, 21)
    thin = ((gray.astype(int) - base > 4) & (rings > 0)).astype(np.uint8) * 255
    clouds = np.hypot(np.arange(wide)[None, :] - 858, np.arange(tall)[:, None] - 378) > 290
    corners = np.abs(np.arange(tall)[:, None] - 378) > 215
    thin[clouds & corners] = 0
    clean = cv2.inpaint(image, cv2.dilate(thin, np.ones((5, 5))), 5, cv2.INPAINT_TELEA)
    save(UI + "ledger_page.png", with_alpha(clean, solid))
    # 右頁挖空，樹從後面露出來。書籤留著。
    hole = np.zeros((tall, wide), np.float32)
    cv2.rectangle(hole, (504, 98), (1222, 653), 1.0, -1)
    hole = cv2.GaussianBlur(hole, (0, 0), 5.0)
    save(UI + "ledger_front.png", with_alpha(clean, solid * (1.0 - hole)))


def badges():
    image = load(UI + "source/badges.jpg")
    cells = []
    for at in (154, 413, 672, 931, 1189):
        cell = image[378 - 122:378 + 122, at - 122:at + 122]
        far = np.hypot(np.arange(244)[None, :] - 122, np.arange(244)[:, None] - 122)
        cells.append(cv2.resize(with_alpha(cell, 118.5 - far), (256, 256), interpolation=cv2.INTER_CUBIC))
    save(UI + "badges.png", np.hstack(cells))


def frame():
    image = load(UI + "source/frame.jpg")[62:694, 76:1270]
    bare = outside(image, 9).astype(np.float32)
    save(UI + "frame.png", with_alpha(image, 1.0 - cv2.GaussianBlur(bare, (0, 0), 0.7)))


def things():
    image = load("art/story/source/things.jpg").astype(np.float32)
    blue, green, red = cv2.split(image)
    # 洋紅的底：紅和藍都比綠多很多。越像底越透明，再把沾到的洋紅拿掉。
    spill = np.minimum(red, blue) - green
    alpha = 1.0 - np.clip((spill - 70) / 110, 0, 1)
    extra = np.where(alpha < 0.98, np.clip(spill, 0, None), 0)
    red, blue = red - extra, blue - extra
    alpha = cv2.erode(alpha, np.ones((2, 2)))
    clean = with_alpha(np.clip(cv2.merge([blue, green, red]), 0, 255).astype(np.uint8), alpha)
    cells = []
    for index in range(8):
        left, top = index % 4 * 352, index // 4 * 352
        cell = clean[top:top + 352, left:left + 352]
        rows, columns = np.where(cell[..., 3] > 40)
        box = cell[rows.min():rows.max() + 1, columns.min():columns.max() + 1]
        size = 244 / max(box.shape[:2])
        small = cv2.resize(box, None, fx=size, fy=size, interpolation=cv2.INTER_AREA)
        out = np.zeros((256, 256, 4), np.uint8)
        y, x = 250 - small.shape[0], (256 - small.shape[1]) // 2
        out[y:y + small.shape[0], x:x + small.shape[1]] = small
        cells.append(out)
    save("art/story/things.png", np.hstack(cells))


if __name__ == "__main__":
    ledger()
    badges()
    frame()
    things()
