"""Original Feng Chia arcade loop. Rebuild with Python 3 and FFmpeg."""
from array import array
from math import exp, sin, tanh, tau
from pathlib import Path
from random import Random
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from render_station import RATE, bass, bell, gong, guitar, kick, place

# Two contrasting eight-bar phrases in D, with a swung pentatonic pickup.
BEAT = 60 / 128
BARS = [
    (38, (54, 57, 64), (74, 78, 81, 0, 83, 81, 78, 76)),
    (47, (54, 59, 62), (78, 0, 74, 71, 0, 74, 76, 78)),
    (43, (55, 59, 62), (79, 0, 83, 81, 79, 76, 74, 0)),
    (45, (55, 61, 64), (76, 78, 76, 73, 69, 0, 71, 73)),
    (38, (54, 57, 64), (74, 78, 81, 0, 86, 81, 83, 81)),
    (42, (54, 57, 61), (78, 0, 76, 74, 73, 0, 71, 69)),
    (43, (55, 59, 62), (71, 74, 76, 0, 79, 78, 76, 74)),
    (45, (55, 61, 64), (73, 76, 81, 0, 0, 81, 83, 85)),
    (47, (54, 59, 62), (86, 0, 83, 81, 78, 0, 74, 76)),
    (42, (54, 57, 61), (78, 81, 78, 76, 73, 0, 69, 0)),
    (43, (55, 59, 62), (71, 74, 79, 0, 83, 86, 83, 81)),
    (38, (54, 57, 64), (78, 0, 74, 76, 78, 0, 81, 0)),
    (40, (55, 59, 64), (83, 79, 76, 0, 71, 74, 76, 79)),
    (45, (55, 61, 64), (81, 0, 76, 78, 76, 73, 69, 0)),
    (38, (54, 57, 64), (74, 0, 81, 83, 86, 0, 81, 78)),
    (45, (55, 61, 64), (76, 0, 73, 69, 0, 69, 71, 73)),
]


def reed(t, f):
    phase = tau * (f*t - .62*(1-exp(-42*t)) + .1*sin(tau*6*t))
    return tanh(1.6*sin(phase) + .48*sin(2*phase)) * exp(-5*t)


def score():
    tune = array("f", [0]) * round(RATE * BEAT * 4 * len(BARS))
    drums = array("f", [0]) * len(tune)
    rng = Random(128)
    for bar, (root, chord, notes) in enumerate(BARS):
        start = bar * 4 * BEAT
        for step, note in enumerate(notes):
            at = start + (step*.5 + .055*(step % 2))*BEAT
            if note:
                place(tune, at, .32, reed, .112, note)
                place(tune, at + .35, .24, bell, .028, note + 12)
            if step % 2:
                for i, string in enumerate(chord):
                    place(tune, at + i*.007, .16, guitar, .05, string)
            else:
                place(tune, at, .33, bass, .22, root + (0, 7, 12, 7)[step//2])
                place(tune, at, .18, kick, .19 if step % 4 == 0 else .1)
        for step in (0, 3, 6, 8, 10, 14):
            place(drums, start + step*BEAT/4, .19, gong, .112, 48 if step % 4 else 43)
        for step in ((4, 12, 13, 14, 15) if bar % 4 == 3 else (4, 12)):
            place(drums, start + step*BEAT/4, .16,
                  lambda t, _: (.6*rng.uniform(-1, 1) + .4*sin(tau*225*t))*exp(-24*t), .19)
    return tune, drums


def voice(t, f):
    phase = tau * (t*f + .8*sin(tau*1.75*t))
    return (.34*sin(phase) + .42*sin(3*phase) + .24*sin(5*phase)) * (1-exp(-24*t))


def market():
    rng = Random(429)
    crowd = array("f", [0]) * (RATE * 17)
    for _ in range(720):
        place(crowd, rng.uniform(0, 17), rng.uniform(.09, .31), voice, .003, rng.uniform(46, 60))
    for start, pitch in ((1.1, 59), (6.3, 54), (12.7, 61)):
        for at, duration, shift in ((0, .17, 0), (.2, .19, 3), (.42, .41, 5), (.9, .36, -2)):
            place(crowd, start + at, duration, voice, .017, pitch + shift)
    return crowd


def encode(name, samples):
    pcm = array("h", (round(32767 * sample) for sample in samples))
    if sys.byteorder == "big":
        pcm.byteswap()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(RATE),
                    "-ac", "1", "-i", "pipe:0", "-c:a", "vorbis", "-strict", "experimental",
                    "-ac", "2", "-q:a", "3", str(Path(__file__).with_name(name + ".ogg"))],
                   input=pcm.tobytes(), check=True)


if __name__ == "__main__":
    tune, drums = score()
    encode("lanterns", tune)
    encode("festival", drums)
    encode("crowd", market())
