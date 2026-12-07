#!/usr/bin/env python3
"""Draws the football's panel texture (equirectangular, 512x256) to
app/assets/models/ball.png: black pentagons at the twelve icosahedron
vertices, thin seams where the panels meet. Original artwork, no license."""
import os

import numpy as np
from PIL import Image

W, H = 1024, 512
phi = (1 + 5 ** 0.5) / 2
ico = np.array([(0, s1, s2 * phi) for s1 in (1, -1) for s2 in (1, -1)]
               + [(s1, s2 * phi, 0) for s1 in (1, -1) for s2 in (1, -1)]
               + [(s2 * phi, 0, s1) for s1 in (1, -1) for s2 in (1, -1)], float)
ico /= np.linalg.norm(ico, axis=1, keepdims=True)
dod = np.array([(x, y, z) for x in (1, -1) for y in (1, -1) for z in (1, -1)]
               + [(0, s1 / phi, s2 * phi) for s1 in (1, -1) for s2 in (1, -1)]
               + [(s1 / phi, s2 * phi, 0) for s1 in (1, -1) for s2 in (1, -1)]
               + [(s2 * phi, 0, s1 / phi) for s1 in (1, -1) for s2 in (1, -1)], float)
dod /= np.linalg.norm(dod, axis=1, keepdims=True)
centres = np.vstack([ico, dod])

u = (np.arange(W) + 0.5) / W
v = (np.arange(H) + 0.5) / H
lon = (u * 2 - 1) * np.pi
lat = (0.5 - v) * np.pi
LON, LAT = np.meshgrid(lon, lat)
d = np.stack([np.cos(LAT) * np.cos(LON), np.sin(LAT), np.cos(LAT) * np.sin(LON)], -1)
dots = d @ centres.T                      # cosine of angle to each centre
ang = np.arccos(np.clip(dots, -1, 1))
order = np.sort(ang, axis=-1)
nearest = np.argmin(ang, axis=-1)
pent = (nearest < 12) & (order[..., 0] < 0.40)
seam = (order[..., 1] - order[..., 0]) < 0.035
img = np.ones((H, W, 3)) * np.array([0.96, 0.96, 0.95])
img[seam] = np.array([0.20, 0.20, 0.22])
img[pent] = np.array([0.06, 0.06, 0.07])
out = os.path.join(os.path.dirname(__file__), '..', 'app', 'assets', 'models', 'ball.png')
Image.fromarray((img * 255).astype(np.uint8)).save(out, optimize=True)
print(out, os.path.getsize(out))
