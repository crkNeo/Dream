"""把 TsubuNova 匯出的連續圖縮成像素、壓成幾階亮度，顏色由遊戲染。執行：python make_flipbooks.py

來源在 tools/fx/，成品是 art/fx/<名字>.png，每張 6 欄 4 列、每格 96 像素。"""
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TILE, COLUMNS, ROWS, STEPS = 96, 6, 4, 6
# 名字：來源、取第幾格到第幾格。前面蓄力太久的、後面只剩零星幾點的都不要。
BOOKS = {
    'frost': ('frost-shock', 0, 30),
    'gather': ('revival-flash', 1, 33),
    'glass': ('glass-break', 9, 35),
    'rays': ('reward-rays', 2, 30),
}

for name, (source, first, last) in BOOKS.items():
    image = np.asarray(Image.open(f'{HERE}/fx/{source}.png').convert('RGBA'), float) / 255
    light = image[..., :3].max(2) * image[..., 3]
    size = light.shape[1] // 6
    cells = []
    for index in np.linspace(first, last, COLUMNS * ROWS).round().astype(int):
        y, x = index // 6 * size, index % 6 * size
        cell = Image.fromarray((light[y:y + size, x:x + size] * 255).astype(np.uint8))
        cells.append(np.asarray(cell.resize((TILE, TILE), Image.BOX), float) / 255)
    top = max(np.percentile(cell, 99.7) for cell in cells)
    cells = [np.round(np.clip(cell / top, 0, 1) ** .8 * STEPS) / STEPS for cell in cells]
    rows = [np.hstack(cells[row * COLUMNS:(row + 1) * COLUMNS]) for row in range(ROWS)]
    sheet = (np.vstack(rows) * 255).astype(np.uint8)
    Image.fromarray(sheet).save(f'{HERE}/../art/fx/{name}.png')
    print(name, sheet.shape)
