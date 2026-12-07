"""Repaints two bad regions of the Eden Arena atlas for this game:
 - the blank background grey that some faces point at (reads as a flat slab)
 - the brown roof-underside texture (reads as a wooden ceiling)
in: eden_base_rgb.png  out: eden_base_fixed.png"""
import numpy as np
from PIL import Image, ImageFilter

im = np.asarray(Image.open('eden_base_rgb.png').convert('RGB')).astype(float)
H, W, _ = im.shape

# 1. background grey -> deep charcoal blue, with a faint vertical gradient so a big
#    flat face does not look like a hole. (The blank atlas colour is exactly 115,115,115.)
grey = np.abs(im - 115).max(axis=2) <= 1.5
yy = np.linspace(0, 1, H)[:, None]
base = np.stack([30 + 14 * yy, 34 + 14 * yy, 46 + 16 * yy], axis=-1) * np.ones((1, W, 1))
im[grey] = base[grey]

# 2. wooden roof underside: brown hue inside its island -> dark steel, keep the grain
x0, x1, y0, y1 = 200, 450, 1410, 1840
sub = im[y0:y1, x0:x1]
r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
brown = (r > g + 8) & (g > b + 4) & (r > 60) & (r < 200)
lum = 0.3 * r + 0.59 * g + 0.11 * b
steel = np.stack([lum * 0.50 + 14, lum * 0.55 + 20, lum * 0.66 + 34], axis=-1)
sub[brown] = steel[brown]
im[y0:y1, x0:x1] = sub

out = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8))
out.save('eden_base_fixed.png')
Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).resize((1024, 1024)).save('/tmp/claude-0/atlas_fixed.png')
print('grey px', int(grey.sum()), 'brown px', int(brown.sum()))
