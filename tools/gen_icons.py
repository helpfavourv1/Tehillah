"""Builds the launcher icon, adaptive icon layers, themed (monochrome) icon, splash
logo, iOS icon set and store icon from one drawing. Needs playwright (Chromium) and
Pillow. Run from the repo root:  python3 tools/gen_icons.py

The drawing is original artwork: a dove in flight with an olive sprig over a football,
on a crimson ground with gold rays."""
import io, math, os
from PIL import Image
from playwright.sync_api import sync_playwright

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
RES = os.path.join(ROOT, 'app/android/app/src/main/res')
IOS = os.path.join(ROOT, 'app/ios/Runner/Assets.xcassets')
STORE = os.path.join(ROOT, 'docs/store')
TOP, BOTTOM, SPLASH = '#C23A3A', '#5A1010', '#8E2525'

def pent(cx,cy,r,rot=-90):
    return ' '.join(f"{cx+r*math.cos(math.radians(rot+72*i)):.1f},{cy+r*math.sin(math.radians(rot+72*i)):.1f}" for i in range(5))
def ball(cx,cy,R,dark="#10281B"):
    s=f'<circle cx="{cx}" cy="{cy}" r="{R}" fill="url(#ballg)"/>'
    r=R*0.34
    s+=f'<polygon points="{pent(cx,cy,r)}" fill="{dark}"/>'
    for i in range(5):
        a=math.radians(-90+72*i)
        x1,y1=cx+r*math.cos(a),cy+r*math.sin(a)
        x2,y2=cx+R*0.62*math.cos(a),cy+R*0.62*math.sin(a)
        s+=f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{dark}" stroke-width="{R*0.045:.1f}" stroke-linecap="round"/>'
        # outer partial patches
        ox,oy=cx+R*0.86*math.cos(a+math.radians(36)),cy+R*0.86*math.sin(a+math.radians(36))
        s+=f'<polygon points="{pent(ox,oy,R*0.17,-90+72*i+36+180)}" fill="{dark}"/>'
    s+=f'<circle cx="{cx}" cy="{cy}" r="{R}" fill="none" stroke="#0E2217" stroke-opacity="0.18" stroke-width="{R*0.03:.1f}"/>'
    return s

def dove(tx=0,ty=0,s=1.0):
    g=f'<g transform="translate({tx},{ty}) scale({s})">'
    # far wing (behind), lighter grey
    g+='<path d="M520 400 C 470 330 430 250 440 170 C 470 200 500 215 520 215 C 520 170 540 130 575 100 C 585 160 600 215 625 270 C 640 320 640 370 620 410 Z" fill="#CFD8E3"/>'
    # tail
    g+='<path d="M400 440 L 250 520 C 270 480 280 465 300 450 C 285 445 270 440 255 430 C 300 420 350 405 410 395 Z" fill="#E8EDF3"/>'
    # body
    g+='<path d="M380 430 C 380 380 440 350 520 340 C 590 332 630 310 650 280 C 665 258 695 250 715 262 C 738 276 740 306 720 322 C 704 334 690 336 688 350 C 684 400 630 470 540 490 C 470 505 395 485 380 430 Z" fill="#FFFFFF"/>'
    # near wing, large, sweeping up with feather scallops
    g+='<path d="M560 400 C 500 360 400 330 330 250 C 300 215 280 170 285 120 C 330 150 365 160 395 152 C 380 110 385 70 410 30 C 440 70 470 100 505 112 C 505 80 520 55 545 35 C 565 85 585 130 610 170 C 650 235 660 320 640 390 C 625 430 585 430 560 400 Z" fill="#FFFFFF"/>'
    g+='<path d="M395 152 C 440 190 480 250 520 330 M505 112 C 530 170 560 240 575 330 M335 250 C 400 262 460 300 520 350" stroke="#C9D3DE" stroke-width="7" fill="none" stroke-linecap="round"/>'
    # eye
    g+='<circle cx="702" cy="288" r="9" fill="#14202E"/>'
    # beak
    g+='<path d="M726 284 L 772 300 L 728 312 Z" fill="#F2A93B"/>'
    # olive sprig in beak
    g+='<path d="M770 301 C 806 322 812 366 778 396" stroke="#7FBF6A" stroke-width="9" fill="none" stroke-linecap="round"/>'
    for (x,y,r) in ((806,330,-60),(812,364,20),(792,394,-35)):
        g+=f'<ellipse cx="{x}" cy="{y}" rx="30" ry="13" fill="#7FBF6A" transform="rotate({r} {x} {y})"/>'
    return g+'</g>'

DEFS = f'''<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{TOP}"/><stop offset="1" stop-color="{BOTTOM}"/></linearGradient>
<linearGradient id="ballg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#DCE3EC"/></linearGradient>
<radialGradient id="glow" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#FFE08A" stop-opacity="0.5"/><stop offset="1" stop-color="#FFE08A" stop-opacity="0"/></radialGradient></defs>'''
RAYS = ''.join(f'<line x1="512" y1="610" x2="{512 + 520 * math.cos(math.radians(a)):.0f}" y2="{610 + 520 * math.sin(math.radians(a)):.0f}" stroke="#FFE08A" stroke-opacity="0.10" stroke-width="34" stroke-linecap="round"/>' for a in range(-165, -14, 30))
GROUND = f'<rect width="1024" height="1024" fill="url(#bg)"/>{RAYS}<circle cx="512" cy="330" r="330" fill="url(#glow)"/>'
ART = dove(100, 50, 0.88) + ball(512, 780, 170, dark="#14202E")


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">{DEFS}{body}</svg>'


def scaled(body, s, dx=0, dy=0):
    return f'<g transform="translate({512 + dx} {512 + dy}) scale({s}) translate(-512 -512)">{body}</g>'


def render(page, body, transparent):
    page.set_content(f'<html><body style="margin:0;background:transparent">{svg(body)}</body></html>')
    png = page.screenshot(omit_background=transparent, clip={'x': 0, 'y': 0, 'width': 1024, 'height': 1024})
    return Image.open(io.BytesIO(png)).convert('RGBA')


def save(img, path, size, opaque=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out = img.resize((size, size), Image.LANCZOS)
    if opaque:
        out = out.convert('RGB')
    out.save(path)


def monochrome(fg):
    # White parts of the drawing stay, dark parts (ball panels, eye) become holes.
    px = fg.load()
    out = Image.new('RGBA', fg.size, (0, 0, 0, 0))
    po = out.load()
    for y in range(fg.size[1]):
        for x in range(fg.size[0]):
            r, g, b, a = px[x, y]
            luma = (0.299 * r + 0.587 * g + 0.114 * b) / 255
            k = max(0.0, min(1.0, (luma - 0.35) / 0.3))
            po[x, y] = (0, 0, 0, int(a * k))
    return out


with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(viewport={'width': 1024, 'height': 1024})
    master = render(page, GROUND + ART, False)
    background = render(page, GROUND, False)
    foreground = render(page, scaled(ART, 0.66, -22, 0), True)
    logo = render(page, scaled(ART, 0.92, -22, 0), True)
    browser.close()
mono = monochrome(foreground)

# Android: legacy icon, adaptive layers (108dp canvas), themed icon.
for name, px in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)):
    save(master, f'{RES}/mipmap-{name}/ic_launcher.png', px)
for name, px in (('mdpi', 108), ('hdpi', 162), ('xhdpi', 216), ('xxhdpi', 324), ('xxxhdpi', 432)):
    save(background, f'{RES}/mipmap-{name}/ic_launcher_background.png', px)
    save(foreground, f'{RES}/mipmap-{name}/ic_launcher_foreground.png', px)
    save(mono, f'{RES}/mipmap-{name}/ic_launcher_monochrome.png', px)
os.makedirs(f'{RES}/mipmap-anydpi-v26', exist_ok=True)
open(f'{RES}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
''')

# Android splash: the logo for Android 11 and older, plus the colour used by every version.
save(logo, f'{RES}/drawable-nodpi/splash_logo.png', 384)
open(f'{RES}/values/colors.xml', 'w').write(f'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="splash_background">{SPLASH}</color>
</resources>
''')
launch = '''<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/splash_background" />
    <item>
        <bitmap android:gravity="center" android:src="@drawable/splash_logo" />
    </item>
</layer-list>
'''
for d in ('drawable', 'drawable-v21'):
    open(f'{RES}/{d}/launch_background.xml', 'w').write(launch)

# iOS: every size in the existing icon set (opaque), and the launch image.
icons = f'{IOS}/AppIcon.appiconset'
for f in os.listdir(icons):
    if f.endswith('.png'):
        stem = f[len('Icon-App-'):-4]
        size, scale = stem.split('@')
        save(master, f'{icons}/{f}', round(float(size.split('x')[0]) * int(scale[:-1])), opaque=True)
for scale, suffix in ((1, ''), (2, '@2x'), (3, '@3x')):
    save(logo, f'{IOS}/LaunchImage.imageset/LaunchImage{suffix}.png', 168 * scale)

# Store listing icon.
save(master, f'{STORE}/play_icon_512.png', 512, opaque=True)
print('icons written')
