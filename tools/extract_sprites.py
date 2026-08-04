#!/usr/bin/env python3
"""Extract the original Vlak sprites from VLAK.PNG into game-ready PNGs.

Usage: python3 tools/extract_sprites.py tools/original/SOURCE/VLAK.PNG assets/

The 1993 sheet is 320x200, laid out as a 16x16 grid of cells (20 columns).
Row 0 holds the 19 collectible items in the order the scene format uses them,
letters A..S, matching the legend in VLAK.ASM:

    A krystal   B koruna   C strom     D jablko   E krava
    F tresne    G rybnik   H zirafa    I zmrzlina J dort
    K pocitac   L auto     M balon     N budik    O slon
    P vino      Q penize   R letadlo   S Lemming

Row 7 (y=112) holds the locomotive facing four ways, then the gate opening
frames, then the wall tile.

The sheet's background is palette index 0; it becomes transparent so the
sprites can be drawn as billboards in the 3D world.

The original is released as freeware by Miroslav Nemecek, who explicitly
permits reuse of its graphics, sounds and source for any purpose.
"""
import sys
from pathlib import Path

from PIL import Image

CELL = 16
ITEM_ROW = 0
ITEM_LETTERS = "ABCDEFGHIJKLMNOPQRS"  # 19 items, columns 0..18 of row 0
LOCO_ROW_Y = 112
LOCO_COLUMNS = {"loco_side": 0, "loco_front": 1, "loco_side_b": 2, "loco_back": 3}
SCALE = 8  # nearest-neighbour upscale keeps the pixels crisp as a 3D texture


def cell(sheet: Image.Image, col: int, y: int) -> Image.Image:
    return sheet.crop((col * CELL, y, col * CELL + CELL, y + CELL))


def with_transparent_background(img: Image.Image, bg_index: int) -> Image.Image:
    """Palette index bg_index -> fully transparent; everything else opaque."""
    rgba = img.convert("RGBA")
    px = img.load()
    out = rgba.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y] == bg_index:
                out[x, y] = (0, 0, 0, 0)
    return rgba


def save(img: Image.Image, path: Path) -> None:
    img.resize((img.width * SCALE, img.height * SCALE), Image.NEAREST).save(path)


def main() -> None:
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    sheet = Image.open(src)
    if sheet.mode != "P":
        raise SystemExit(f"expected a palettised image, got mode {sheet.mode}")
    if sheet.size != (320, 200):
        raise SystemExit(f"expected a 320x200 sheet, got {sheet.size}")

    bg = sheet.getpixel((sheet.width - 1, 0))  # top-right corner is background

    items_dir = dst / "items"
    items_dir.mkdir(parents=True, exist_ok=True)
    for col, letter in enumerate(ITEM_LETTERS):
        sprite = with_transparent_background(cell(sheet, col, ITEM_ROW), bg)
        if sprite.getbbox() is None:
            raise SystemExit(f"item {letter} (column {col}) is empty - wrong row?")
        save(sprite, items_dir / f"{letter}.png")
    print(f"extracted {len(ITEM_LETTERS)} item sprites to {items_dir}")

    train_dir = dst / "train"
    train_dir.mkdir(parents=True, exist_ok=True)
    for name, col in LOCO_COLUMNS.items():
        sprite = with_transparent_background(cell(sheet, col, LOCO_ROW_Y), bg)
        if sprite.getbbox() is None:
            raise SystemExit(f"{name} (column {col}) is empty - wrong row?")
        save(sprite, train_dir / f"{name}.png")
    print(f"extracted {len(LOCO_COLUMNS)} locomotive sprites to {train_dir}")

    write_icons(with_transparent_background(cell(sheet, 0, LOCO_ROW_Y), bg), dst)


# Warm cream reads well behind the locomotive's blue body and red wheels;
# the original's own dark navy left a low-contrast blue blob at launcher size.
ICON_BG = (245, 232, 205, 255)

# Android adaptive icons are 432x432 but the launcher may mask away everything
# outside the central 66% (~285px). Artwork drawn edge-to-edge gets cropped to
# an unrecognisable blob, so the locomotive is fitted inside a safe box well
# within that circle, and the background is supplied as its own layer.
ADAPTIVE_SIZE = 432
ADAPTIVE_SAFE_FRACTION = 0.56


def fitted(sprite: Image.Image, canvas: int, fraction: float) -> Image.Image:
    """Sprite scaled to `fraction` of `canvas`, centred on a transparent square."""
    box = int(canvas * fraction)
    bbox = sprite.getbbox()  # trim the sheet cell's empty margins first
    art = sprite.crop(bbox)
    scale = max(1, min(box // art.width, box // art.height))
    art = art.resize((art.width * scale, art.height * scale), Image.NEAREST)
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    out.alpha_composite(art, ((canvas - art.width) // 2, (canvas - art.height) // 2))
    return out


def write_icons(loco: Image.Image, dst: Path) -> None:
    # Square icon (Godot project icon, Android legacy launcher icon).
    square = Image.new("RGBA", (512, 512), ICON_BG)
    square.alpha_composite(fitted(loco, 512, 0.78))
    square.save(dst / "icon.png")

    # Adaptive foreground: transparent, art kept inside the mask-safe centre.
    fitted(loco, ADAPTIVE_SIZE, ADAPTIVE_SAFE_FRACTION).save(dst / "icon_foreground.png")

    # Adaptive background: a plain layer the launcher masks to its own shape.
    Image.new("RGBA", (ADAPTIVE_SIZE, ADAPTIVE_SIZE), ICON_BG).save(
        dst / "icon_background.png"
    )

    # App Store marketing icon: 1024x1024 and **no alpha channel** - App Store
    # Connect rejects icons that carry transparency, even if fully opaque.
    ios = Image.new("RGB", (1024, 1024), ICON_BG[:3])
    art = fitted(loco, 1024, 0.78)
    ios.paste(art, (0, 0), art)
    ios.save(dst / "icon_ios_1024.png")
    print(f"wrote icon.png (512), icon_foreground.png and icon_background.png "
          f"({ADAPTIVE_SIZE}, art at {int(ADAPTIVE_SAFE_FRACTION * 100)}% for the mask safe zone)")


if __name__ == "__main__":
    main()
