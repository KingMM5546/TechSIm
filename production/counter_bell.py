"""Build 2 single-strike counter bell studies. Original contact and modal synthesis.
Generate auditions only. Existing foley and all music files remain read-only.
"""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf

SAMPLE_RATE = 44100


def render(seed, striker, modes, length):
    r = np.random.default_rng(seed)
    t = np.arange(round(length * SAMPLE_RATE)) / SAMPLE_RATE
    # A felt-damped button immediately hits the edge of a suspended brass dome.
    hit = signal.sosfilt(signal.butter(2, (350, 4800), "bandpass",
                                       fs=SAMPLE_RATE, output="sos"), r.standard_normal(len(t)))
    body = np.sin(2 * np.pi * (205 + 34 * np.exp(-190*t)) * t)
    x = striker * (hit * np.exp(-t * 190) + body * 0.22 * np.exp(-t * 108))
    delay = np.maximum(0, t - .004)
    for f, gain, decay in modes:
        x += gain * np.sin(2*np.pi*f*delay) * (1 - np.exp(-delay*1550)) * np.exp(-decay*delay)
    # Very early reflections off the counter, not a second strike.
    dry = x.copy()
    for dt, gain in [(0.0113, .075), (0.019, -.056), (0.031, .028)]:
        offset = round(dt * SAMPLE_RATE)
        x[offset:] += gain * dry[:-offset]
    x[-3600:] *= np.linspace(1, 0, 3600)**2
    x[:24] *= np.linspace(0, 1, 24)
    return x / np.max(abs(x)) * 0.64


if __name__ == "__main__":
    out = Path("build/two")
    out.mkdir(parents=True, exist_ok=True)
    brass = render(44, 0.55, [(1034, .86, 5.8), (1037.2, .29, 8.1),
                              (2178, .32, 10.2), (2927, .17, 17.2),
                              (3793, .08, 36), (5689, .04, 54)], 1.20)
    steel = render(96, .38, [(1450, 1, 6.6), (1452.8, .27, 7.8),
                              (2758, .36, 9.8), (3343, .21, 16),
                              (4368, .095, 15), (5559, .04, 41)], 1.02)
    for name, sound in [("Brass", brass), ("Chrome", steel)]:
        sf.write(out/(name + ".wav"), sound, SAMPLE_RATE, subtype="PCM_16")
        print(name, "peak %.1f dBFS" % (20*np.log10(np.max(abs(sound)))),
              "RMS %.1f dBFS" % (10*np.log10(np.mean(sound**2))))
