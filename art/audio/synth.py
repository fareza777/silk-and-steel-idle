"""Synthesise every sound in the game: tactile SFX and natural ambience.
No instruments, no melodies — filtered noise and damped physical modes only.

python art/audio/synth.py   -> assets/audio/*.ogg
"""
import pathlib
import subprocess
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio"
rng = np.random.default_rng(7)


def env(n, attack=0.002, decay=0.1):
    t = np.arange(n) / SR
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-t / decay)


def noise(sec):
    return rng.standard_normal(int(SR * sec))


def band(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return signal.lfilter(b, a, x)


def lowpass(x, hz, order=2):
    b, a = signal.butter(order, hz / (SR / 2))
    return signal.lfilter(b, a, x)


def modes(sec, freqs, decays, amps):
    """Damped inharmonic modes: how struck wood and metal actually ring."""
    t = np.arange(int(SR * sec)) / SR
    return sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d, a in zip(freqs, decays, amps))


def norm(x, peak=0.85):
    x = x - np.mean(x)
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def save(name, x, loop=False):
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        wav = pathlib.Path(d) / f"{name}.wav"
        wavfile.write(wav, SR, (norm(x) * 32767).astype(np.int16))
        q = "3" if loop else "4"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", q, str(OUT / f"{name}.ogg")], check=True)
    print(name, f"{len(x) / SR:.2f}s")


def wood_click():
    x = modes(0.12, [1800, 2950, 4400], [0.012, 0.008, 0.005], [1, .6, .3]) + band(noise(0.12), 2000, 6000) * env(int(SR * .12), .0005, .008) * .5
    return x * env(len(x), .0005, .03)


def coins():
    out = np.zeros(int(SR * .5))
    for k in range(5):
        start = int(SR * (0.03 + k * 0.06 + rng.uniform(0, .02)))
        f = rng.uniform(3200, 5200)
        hit = modes(0.25, [f, f * 1.47, f * 2.09], [0.06, 0.04, 0.03], [1, .5, .3]) * (0.9 ** k)
        out[start:start + len(hit)] += hit[: len(out) - start]
    return out


def anvil():
    x = modes(1.0, [640, 1730, 2980, 4110], [0.35, 0.22, 0.15, 0.09], [1, .7, .45, .3])
    x += band(noise(1.0), 1500, 8000) * env(int(SR * 1.0), .0003, .01) * 2
    return x


def loom():
    clack = wood_click()
    swish = band(noise(0.35), 400, 2500) * np.hanning(int(SR * .35)) * .4
    out = np.zeros(int(SR * .6))
    out[: len(swish)] += swish
    out[int(SR * .3): int(SR * .3) + len(clack)] += clack
    return out


def sail():
    n = int(SR * .5)
    x = band(noise(.5), 150, 3000) * env(n, .004, .12)
    flutter = 1 + .6 * np.sin(2 * np.pi * 24 * np.arange(n) / SR)
    return x * flutter


def parchment():
    n = int(SR * .45)
    crackle = band(noise(.45), 1500, 9000) * (rng.random(n) > .985) * 3
    return (band(noise(.45), 800, 6000) * .25 + crackle) * np.hanning(n)


def wind(sec=20):
    x = lowpass(noise(sec), 600, 2)
    t = np.arange(len(x)) / SR
    gust = .55 + .45 * np.sin(2 * np.pi * t / sec * 3) * np.sin(2 * np.pi * t / sec * 1)
    whistle = band(noise(sec), 700, 1100, 2) * .15 * (.5 + .5 * np.sin(2 * np.pi * t / sec * 2))
    y = (x * gust + whistle)
    return crossfade_loop(y)


def waves(sec=20):
    t = np.arange(int(SR * sec)) / SR
    surge = np.clip(np.sin(2 * np.pi * t / (sec / 4)), 0, None) ** 2
    wash = lowpass(noise(sec), 1800) * (.25 + surge)
    hiss = band(noise(sec), 3000, 9000) * surge * .25
    return crossfade_loop(wash + hiss)


def crossfade_loop(x, fade=1.5):
    n = int(SR * fade)
    head, tail = x[:n], x[-n:]
    ramp = np.linspace(0, 1, n)
    body = x[n:-n].copy()
    return np.concatenate([tail * (1 - ramp) + head * ramp, body])


save("tap", wood_click())
save("coins", coins())
save("anvil", anvil())
save("loom", loom())
save("sail", sail())
save("parchment", parchment())
save("amb_wind", wind(), loop=True)
save("amb_waves", waves(), loop=True)
