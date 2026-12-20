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


def regions(mask):
    """Splits the cloth into the parts of a kit (found on the emulator by
    painting each panel its own colour): torso, sleeves, shorts and socks."""
    from scipy import ndimage as ndi
    lab, _ = ndi.label(ndi.binary_opening(mask, iterations=2))
    rows = np.mgrid[0:N, 0:N][0]
    sleeves = (lab == 4) | ((lab == 2) & (rows >= SLEEVE_ROWS))
    return {
        "torso": lab == 1,
        "sleeves": sleeves,
        "shorts": (lab == 2) & (rows < SLEEVE_ROWS),
        "socks": lab == 3,
        "band": lab == 8,
    }


# Rows of the right-hand panel above which it is the shorts, below the right sleeve.
SLEEVE_ROWS = 330


def solid(h):
    return np.tile(hex_rgb(h), (N, N, 1))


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


def paint_parts(plain_name, parts, mask, out_name):
    """Like paint, with a different pattern on each part of the kit."""
    reg = regions(mask)
    pattern = parts["torso"].copy()
    for name in ("sleeves", "shorts", "socks"):
        pattern = np.where(reg[name][..., None], parts[name], pattern)
    pattern = np.where(reg["band"][..., None], solid("#141414"), pattern)  # the captain's armband
    paint(plain_name, pattern, mask, out_name)


def main():
    mask = cloth_mask()
    OUT.mkdir(parents=True, exist_ok=True)
    crimson, navy = hex_rgb("#B3123A"), hex_rgb("#101E4F")
    white, black = hex_rgb("#F4F4F2"), hex_rgb("#141414")
    yellow, emerald = hex_rgb("#E8DD1B"), hex_rgb("#0E9C62")
    steel = hex_rgb("#1D2733")
    # Home: crimson and navy, wide vertical stripes.
    paint_parts("home_outfield.webp", {
        "torso": stripes(64, 0.5, crimson, navy), "sleeves": solid("#B3123A"),
        "shorts": solid("#101E4F"), "socks": solid("#B3123A")}, mask, "home_outfield.webp")
    # Home keeper: bright yellow with a dark diagonal sash.
    paint("home_keeper.webp",
          np.where((stripes(420, 0.22, steel, yellow, np.pi / 4)[..., 0:1] < 100), steel, yellow),
          mask, "home_keeper.webp")
    # Away keeper: emerald with fine dark pinstripes.
    paint("away_keeper.webp", stripes(30, 0.12, steel, emerald), mask, "away_keeper.webp")
    # Opponent designs (KitLibrary.opponentShirts), one pattern per kit part.
    sky, sky2 = hex_rgb("#7FC4EE"), hex_rgb("#6DB6E6")
    amber, red = hex_rgb("#F2A900"), hex_rgb("#D8202F")
    paint_parts("away_outfield.webp", {
        "torso": stripes(52, 0.5, white, black), "sleeves": stripes(52, 0.5, white, black),
        "shorts": solid("#141414"), "socks": solid("#141414")}, mask, "away_outfield.webp")
    paint_parts("away_outfield.webp", {
        "torso": solid("#F4F4F2"), "sleeves": solid("#101E4F"),
        "shorts": solid("#101E4F"), "socks": solid("#F4F4F2")}, mask, "away_navy_white.webp")
    paint_parts("away_outfield.webp", {
        "torso": stripes(96, 0.5, sky, sky2), "sleeves": stripes(96, 0.5, sky, sky2),
        "shorts": solid("#F4F4F2"), "socks": solid("#7FC4EE")}, mask, "away_sky.webp")
    paint_parts("away_outfield.webp", {
        "torso": solid("#D8202F"), "sleeves": solid("#F4F4F2"),
        "shorts": solid("#F4F4F2"), "socks": solid("#D8202F")}, mask, "away_red_white.webp")
    paint_parts("away_outfield.webp", {
        "torso": stripes(70, 0.5, amber, black), "sleeves": solid("#141414"),
        "shorts": solid("#141414"), "socks": solid("#F2A900")}, mask, "away_amber_black.webp")
    print("kits written to", OUT)


if __name__ == "__main__":
    main()
