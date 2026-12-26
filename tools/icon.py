"""Murloot icon: logo/icon.png (the murloc with binoculars, drawn by logo/icon.js) in the sizes the addon uses.
Run: python tools/icon.py (needs Pillow)"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
logo = Image.open(ROOT / "logo/icon.png").convert("RGBA")
for size, name in ((256, "Icon"), (64, "Minimap")):
    logo.resize((size, size), Image.LANCZOS).save(ROOT / f"Murloot/Media/{name}.tga")
