#!/usr/bin/env python3
"""Paints the four kit textures from the plain ones in tools/kit_base.

The figure is dressed from a single 1024x1024 atlas, so a kit is the atlas with
its shirt, sleeve and shorts panels recoloured. The panels are found by
comparing the plain red, blue and yellow kits (they differ only on cloth), the
cloth's own shading is kept so folds still read, and a stripe pattern is laid
over it. No club names, crests or sponsors: classic stripe designs only.

Usage: python3 tools/gen_kits.py   (writes app/assets/models/kits/*.webp)
Needs numpy and PIL.
"""
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent
BASE = ROOT / "kit_base"
OUT = ROOT.parent / "app" / "assets" / "models" / "kits"
N = 1024


def load(name):
    return np.asarray(Image.open(BASE / name).convert("RGB")).astype(np.float32)


def cloth_mask():
    a, b, c = load("home_outfield.webp"), load("away_outfield.webp"), load("home_keeper.webp")
    diff = np.maximum(np.abs(a - b).sum(2), np.abs(a - c).sum(2))
    return diff > 90


def hex_rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)


def stripes(period, duty, first, second, angle=0.0):
    """Atlas-space stripes: `first` for the first `duty` of each period."""
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    t = np.cos(angle) * xx + np.sin(angle) * yy
    phase = (t % period) / period
    return np.where((phase < duty)[..., None], first, second)


def paint(plain_name, pattern, mask, out_name):
    plain = load(plain_name)
    luma = plain @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    shade = luma / max(float(np.median(luma[mask])), 1.0)
    shade = np.clip(shade, 0.45, 1.35)[..., None]
    painted = np.clip(pattern * shade, 0, 255)
    out = np.where(mask[..., None], painted, plain)
    # A soft edge so the cloth does not look cut out of the skin around it.
    Image.fromarray(out.astype(np.uint8)).save(OUT / out_name, quality=92, method=6)


def main():
    mask = cloth_mask()
    OUT.mkdir(parents=True, exist_ok=True)
    crimson, navy = hex_rgb("#B3123A"), hex_rgb("#101E4F")
    white, black = hex_rgb("#F4F4F2"), hex_rgb("#141414")
    yellow, emerald = hex_rgb("#E8DD1B"), hex_rgb("#0E9C62")
    steel = hex_rgb("#1D2733")
    # Home: crimson and navy, wide vertical stripes.
    paint("home_outfield.webp", stripes(64, 0.5, crimson, navy), mask, "home_outfield.webp")
    # Away: black and white, the classic thin vertical stripes.
    paint("away_outfield.webp", stripes(52, 0.5, white, black), mask, "away_outfield.webp")
    # Home keeper: bright yellow with a dark diagonal sash.
    paint("home_keeper.webp",
          np.where((stripes(420, 0.22, steel, yellow, np.pi / 4)[..., 0:1] < 100), steel, yellow),
          mask, "home_keeper.webp")
    # Away keeper: emerald with fine dark pinstripes.
    paint("away_keeper.webp", stripes(30, 0.12, steel, emerald), mask, "away_keeper.webp")
    # Opponent designs (shirts an opponent can wear; see KitLibrary.opponentShirts).
    paint("away_outfield.webp", stripes(150, 0.5, white, navy, 0.0), mask, "away_navy_white.webp")
    paint("away_outfield.webp", np.tile(hex_rgb("#7FC4EE"), (N, N, 1)), mask, "away_sky.webp")
    paint("away_outfield.webp", stripes(150, 0.5, hex_rgb("#D8202F"), white, 0.0), mask, "away_red_white.webp")
    paint("away_outfield.webp", stripes(150, 0.5, hex_rgb("#F2A900"), black, 0.0), mask, "away_amber_black.webp")
    print("kits written to", OUT)


if __name__ == "__main__":
    main()
