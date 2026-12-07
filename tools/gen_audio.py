#!/usr/bin/env python3
"""Synthesises every sound the app plays into app/assets/audio/*.wav.

Pure numpy/scipy, deterministic (fixed seed), 22.05 kHz mono 16-bit. Nothing is
sampled from anyone else's recording, so there is nothing to license.
Usage: python3 tools/gen_audio.py
"""
import os
import wave

import numpy as np
from scipy import signal

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'app', 'assets', 'audio')
rng = np.random.default_rng(7)


def t_of(seconds):
    return np.arange(int(SR * seconds)) / SR


def noise(seconds):
    return rng.standard_normal(int(SR * seconds))


def band(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype='band', fs=SR, output='sos')
    return signal.sosfilt(sos, x)


def low(x, hz, order=2):
    return signal.sosfilt(signal.butter(order, hz, btype='low', fs=SR, output='sos'), x)


def high(x, hz, order=2):
    return signal.sosfilt(signal.butter(order, hz, btype='high', fs=SR, output='sos'), x)


def env(n, attack, release, curve=1.0):
    e = np.ones(n)
    a = max(int(attack * SR), 1)
    r = max(int(release * SR), 1)
    e[:a] = np.linspace(0, 1, a) ** curve
    e[-r:] = np.minimum(e[-r:], np.linspace(1, 0, r) ** curve)
    return e


def norm(x, peak=0.85):
    m = np.max(np.abs(x))
    return x / m * peak if m > 0 else x


def voices(seconds, f0_start, f0_end, count, formants, seed=0):
    """A crowd of vowel-like voices: harmonic stacks through formant filters."""
    r = np.random.default_rng(seed)
    n = int(SR * seconds)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for _ in range(count):
        f0 = r.uniform(110, 330)
        glide = np.linspace(f0 * f0_start, f0 * f0_end, n)
        vib = 1 + 0.012 * np.sin(2 * np.pi * r.uniform(4, 7) * t + r.uniform(0, 6))
        phase = 2 * np.pi * np.cumsum(glide * vib) / SR
        v = sum(np.sin(phase * h) / h for h in range(1, 14))
        out += v * r.uniform(0.5, 1) * (0.6 + 0.4 * np.sin(2 * np.pi * r.uniform(0.3, 1.2) * t + r.uniform(0, 6)))
    shaped = sum(band(out, f - w, f + w, 2) * g for f, w, g in formants)
    return shaped / count ** 0.5


def save(name, x):
    os.makedirs(OUT, exist_ok=True)
    pcm = np.int16(np.clip(x, -1, 1) * 32767)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f'{name}.wav  {len(x) / SR:.2f}s')


def loopable(x, fade):
    """Cross-fades the tail into the head so the loop has no seam."""
    f = int(fade * SR)
    head, tail = x[:f].copy(), x[-f:].copy()
    ramp = np.linspace(0, 1, f)
    body = x[: len(x) - f].copy()
    body[:f] = head * ramp + tail * (1 - ramp)
    return body


def whistle():
    n = int(SR * 0.95)
    t = np.arange(n) / SR
    trill = 1 + 0.35 * np.sign(np.sin(2 * np.pi * 34 * t)) * 0.5 + 0.12 * np.sin(2 * np.pi * 34 * t)
    f = 2870 + 40 * np.sin(2 * np.pi * 5 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
    breath = band(noise(0.95), 2200, 5200) * 0.25
    x = (tone * trill * 0.6 + breath) * env(n, 0.02, 0.09, 1.4)
    save('whistle', norm(x, 0.6))


def kick():
    n = int(SR * 0.28)
    t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * np.cumsum(55 + 110 * np.exp(-t * 38)) / SR) * np.exp(-t * 22)
    slap = high(noise(0.28), 900) * np.exp(-t * 90) * 0.55
    body = band(noise(0.28), 160, 700) * np.exp(-t * 45) * 0.5
    save('kick', norm(thump + slap + body, 0.9))


def net():
    n = int(SR * 0.75)
    t = np.arange(n) / SR
    x = band(noise(0.75), 900, 6500) * (1 + 0.5 * np.sin(2 * np.pi * 16 * t)) * np.exp(-t * 6.5)
    thud = np.sin(2 * np.pi * 85 * t) * np.exp(-t * 28) * 0.7
    save('net', norm(x * 0.9 + thud, 0.8) * env(n, 0.004, 0.2))


def glove():
    n = int(SR * 0.3)
    t = np.arange(n) / SR
    thud = np.sin(2 * np.pi * np.cumsum(70 + 90 * np.exp(-t * 40)) / SR) * np.exp(-t * 26)
    slap = band(noise(0.3), 1200, 4200) * np.exp(-t * 70) * 0.5
    save('glove', norm(thud + slap, 0.85))


def post():
    n = int(SR * 1.3)
    t = np.arange(n) / SR
    modes = [(520, .35, 1), (1310, .25, .7), (2280, .18, .5), (3490, .12, .35), (4720, .08, .22)]
    x = sum(a * np.sin(2 * np.pi * f * t + 0.3 * i) * np.exp(-t / tau) for i, (f, tau, a) in enumerate(modes))
    x = x + high(noise(1.3), 2500) * np.exp(-t * 140) * 0.6
    save('post', norm(x, 0.85))


def roar(seconds, rise, f0a, f0b, formants, bed_gain, seed, decay_at):
    n = int(SR * seconds)
    t = np.arange(n) / SR
    bed = band(noise(seconds), 260, 3200) * (0.7 + 0.3 * np.sin(2 * np.pi * 6.5 * t + np.cumsum(rng.standard_normal(n)) * 0.002))
    vox = voices(seconds, f0a, f0b, 26, formants, seed)
    e = np.minimum(t / rise, 1) ** 1.3 * np.where(t < decay_at, 1, np.exp(-(t - decay_at) * 1.9))
    return (bed * bed_gain + vox * (1 - bed_gain)) * e


def goal():
    x = roar(3.4, 0.45, 0.9, 1.25, [(850, 300, 1.0), (1500, 500, .6), (2800, 700, .25)], 0.55, 3, 1.6)
    # a few claps riding on top
    for k in range(70):
        at = int(rng.uniform(0.5, 2.8) * SR)
        c = high(noise(0.04), 1500) * np.exp(-t_of(0.04) * 160) * rng.uniform(0.04, 0.12)
        x[at:at + len(c)] += c[: len(x) - at]
    save('goal', norm(x, 0.9) * env(len(x), 0.01, 0.4))


def save_sound():
    x = roar(1.8, 0.12, 1.15, 0.8, [(520, 200, 1.0), (900, 260, .5)], 0.4, 11, 0.2)
    save('save', norm(x, 0.85) * env(len(x), 0.01, 0.35))


def miss():
    x = roar(1.7, 0.18, 1.0, 0.65, [(480, 180, 1.0), (820, 240, .45)], 0.4, 21, 0.2)
    save('miss', norm(x, 0.8) * env(len(x), 0.01, 0.35))


def selah():
    n = int(SR * 1.8)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f, a, tau in [(659.3, 1, .9), (987.8, .7, .7), (1318.5, .35, .5), (1975.5, .15, .35)]:
        x += a * np.sin(2 * np.pi * f * t) * np.exp(-t / tau)
    x += 0.4 * np.sin(2 * np.pi * 2.0 * t) * x * 0.3
    save('selah', norm(x, 0.7) * env(n, 0.004, 0.3))


def tap():
    t = t_of(0.05)
    x = np.sin(2 * np.pi * 1900 * t) * np.exp(-t * 110) + 0.3 * np.sin(2 * np.pi * 3800 * t) * np.exp(-t * 160)
    save('tap', norm(x, 0.5))


def crowd_loop():
    secs = 10.0
    n = int(SR * (secs + 1))
    t = np.arange(n) / SR
    murmur = low(band(noise(secs + 1), 180, 2400), 1800)
    swell = 0.75 + 0.25 * np.sin(2 * np.pi * t / secs * 2) + 0.12 * np.sin(2 * np.pi * t / secs * 5 + 1)
    vox = voices(secs + 1, 1.0, 1.0, 40, [(700, 260, 1.0), (1300, 400, .5)], 5) * 0.8
    x = (murmur * 0.6 + vox * 0.5) * swell
    # distant claps and shouts
    for k in range(34):
        at = int(rng.uniform(0, secs) * SR)
        c = band(noise(0.05), 1500, 5000) * np.exp(-t_of(0.05) * 120) * rng.uniform(0.05, 0.16)
        x[at:at + len(c)] += c[: len(x) - at]
    x = loopable(x, 1.0)
    save('crowd_loop', norm(x, 0.6))


def menu_loop():
    secs = 12.0
    n = int(SR * (secs + 1.5))
    t = np.arange(n) / SR
    chords = [[261.6, 329.6, 392.0, 493.9], [220.0, 261.6, 329.6, 392.0], [174.6, 220.0, 261.6, 329.6], [196.0, 246.9, 293.7, 392.0]]
    x = np.zeros(n)
    seg = secs / len(chords)
    for i, ch in enumerate(chords):
        start = i * seg
        for f in ch:
            vib = 1 + 0.002 * np.sin(2 * np.pi * 4.5 * t)
            tone = np.sin(2 * np.pi * f * t * vib) + 0.25 * np.sin(2 * np.pi * 2 * f * t)
            g = np.clip((t - start) / 1.2, 0, 1) * np.clip((start + seg + 1.2 - t) / 1.2, 0, 1)
            x += tone * g * 0.16
        pluck_t = np.arange(int(SR * 1.6)) / SR
        for k, f in enumerate([ch[2] * 2, ch[3] * 2, ch[1] * 2, ch[3] * 2]):
            at = int((start + k * seg / 4) * SR)
            p = np.sin(2 * np.pi * f * pluck_t) * np.exp(-pluck_t * 3.2) * 0.12
            x[at:at + len(p)] += p[: len(x) - at]
    x = loopable(x, 1.5)
    save('menu_loop', norm(x, 0.6))


if __name__ == '__main__':
    whistle(); kick(); net(); glove(); post(); goal(); save_sound(); miss(); selah(); tap(); crowd_loop(); menu_loop()
