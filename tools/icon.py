"""Murloot pictures in the sizes the addon uses: logo/icon.png (the murloc with binoculars, drawn by logo/icon.js)
and logo/minimap.png (the same murloc closer, with blue glass, drawn by logo/minimap.js).
Run: python tools/icon.py (needs Pillow)"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
# The client draws Minimap.tga at about 30 px, one sample per pixel and no smaller copies: fine detail turns to noise
# unless it is softened first, here by way of 40 px.
for name, steps in (("Icon", [(256, Image.LANCZOS)]),
                    ("Minimap", [(64, Image.LANCZOS), (40, Image.LANCZOS), (64, Image.BICUBIC)])):
    picture = Image.open(ROOT / f"logo/{name.lower()}.png").convert("RGBA")
    for size, method in steps:
        picture = picture.resize((size, size), method)
    picture.save(ROOT / f"Murloot/Media/{name}.tga")
