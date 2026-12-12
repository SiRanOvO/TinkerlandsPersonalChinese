import hashlib
import json
import math
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
FONT = Path(sys.argv[1])


def build_font():
    import numpy as np
    from PIL import Image, ImageDraw, ImageFont

    characters = (ROOT / 'src/font_missing.txt').read_text(encoding='utf-8').strip()
    font = ImageFont.truetype(str(FONT), 48)
    needed_height = max(2048, math.ceil(len(characters) / 16) * 72)
    atlas_height = 1 << (needed_height - 1).bit_length()
    assert atlas_height <= 8192, 'Supplemental font atlas is full'
    atlas = Image.new('RGBA', (1024, atlas_height), (255, 255, 255, 0))
    glyphs = []
    for index, ch in enumerate(characters):
        mask = Image.new('L', (60, 68))
        # Zpix at 48px has a 52px advance and a 4px top bearing.
        # Add the game's 8px SDF padding without discarding that bearing.
        ImageDraw.Draw(mask).text((8, 8), ch, font=font, fill=255)
        inside = np.asarray(mask) >= 128
        distance = np.full(inside.shape, 8.5, dtype=np.float32)
        padded = np.pad(inside, 9, constant_values=False)
        for dy in range(-8, 9):
            for dx in range(-8, 9):
                length = (dx * dx + dy * dy) ** 0.5
                if not 0 < length <= 8.5:
                    continue
                other = padded[9 + dy:77 + dy, 9 + dx:69 + dx]
                distance = np.where(inside != other, np.minimum(distance, length), distance)
        signed = np.where(inside, distance - .5, .5 - distance)
        alpha = np.clip(np.rint(127.5 + signed * (255 / 16)), 0, 255).astype(np.uint8)
        glyph = Image.new('RGBA', (60, 68), (255, 255, 255, 0))
        glyph.putalpha(Image.fromarray(alpha))
        x, y = (index % 16) * 64, (index // 16) * 72
        assert y + 68 <= atlas.height
        atlas.paste(glyph, (x, y))
        glyphs.append([ch, ord(ch), x, y])
    atlas.save(ROOT / 'src/font_atlas.png', optimize=True)
    info = {'font_sha256': hashlib.sha256(FONT.read_bytes()).hexdigest(),
            'base_font': 'fontNewIngameTCH', 'cell_size': [60, 68],
            'atlas_size': list(atlas.size), 'glyphs': glyphs}
    (ROOT / 'src/font_metrics.json').write_text(json.dumps(info, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'Baked {len(glyphs)} missing glyphs')



if __name__ == '__main__':
    expected = json.loads((ROOT / 'src/font_metrics.json').read_text(encoding='utf-8'))
    if hashlib.sha256(FONT.read_bytes()).hexdigest() != expected['font_sha256']:
        raise ValueError('Legacy Zpix font hash mismatch')
    build_font()
