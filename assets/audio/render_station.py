"""Render the original Taichung Station score with Python 3 and FFmpeg."""
from array import array
from math import exp, sin, tanh, tau
from pathlib import Path
from random import Random
import subprocess
import sys

RATE = 24000
BPM = 116
BAR = 240 / BPM
# Each bar lists bass root, guitar voicing, and the lead on a swung sixteenth grid.
# The opening ascent quotes the game's original three-note station motif.
SCORE = (
    (43, (55, 59, 62, 69), (67, 69, 71, 74, None, 71, 69, None)),
    (40, (55, 59, 62, 66), (67, None, 71, 74, 76, 74, 71, None)),
    (36, (55, 59, 64, 67), (76, 74, 71, None, 69, 71, 67, None)),
    (38, (54, 60, 62, 69), (69, None, 74, 71, 69, 67, None, None)),
    (43, (59, 62, 66, 69), (None, 74, None, 74, 71, 76, None, 74)),
    (45, (55, 60, 64, 71), (71, 72, 76, None, 79, 76, 72, 71)),
    (47, (57, 62, 66, 69), (74, 71, None, 69, 66, None, 69, 71)),
    (38, (54, 60, 64, 69), (67, None, 69, 71, 74, 69, 66, None)),
    (40, (55, 59, 62, 71), (83, None, None, 81, 79, 76, None, 74)),
    (36, (55, 59, 64, 69), (None, 76, 79, None, 83, 81, 79, 76)),
    (43, (57, 59, 62, 74), (74, None, 76, 79, None, 74, 71, 69)),
    (38, (54, 60, 64, 67), (69, 67, 66, None, 69, 74, None, None)),
    (36, (55, 59, 64, 67), (76, None, 79, 81, 79, None, 76, 74)),
    (38, (57, 60, 66, 67), (74, 71, 69, 66, 67, None, 69, None)),
    (43, (55, 59, 66, 69), (67, None, 74, None, 71, 69, 67, None)),
    (38, (54, 60, 62, 69), (None, 69, None, 74, 76, 74, 71, 69)),
)
ARRANGEMENT = (
    0, 3, 0, 1, 2, 3, 0, 4, 5, 3,
    6, 5, 6, 7, 0, 1, 2, 3,
    8, 9, 10, 11, 8, 12, 9, 13,
    4, 5, 6, 7, 0, 4, 12, 13, 14, 15,
)
FRAMES = round(len(ARRANGEMENT) * BAR * RATE)


def pitch(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def place(track, time, duration, voice, gain, midi=60):
    start = round(time * RATE)
    frames = round(duration * RATE)
    frequency = pitch(midi)
    for frame in range(frames):
        t = frame / RATE
        env = min(1, t / .005, (frames - 1 - frame) / (RATE * .018))
        track[(start + frame) % len(track)] += voice(t, frequency) * env * gain


def lead(t, f):
    phase = tau * (f * t + .14 * sin(tau * 5.1 * t))
    return (.74 * sin(phase) + .20 * sin(2 * phase) + .06 * sin(5 * phase)) * exp(-4 * t)


def bass(t, f):
    phase = tau * f * t
    return (.72 * sin(phase) + .20 * sin(2 * phase) + .08 * sin(3 * phase)) * exp(-7 * t)


def guitar(t, f):
    phase = tau * f * t
    return tanh(2.3 * (sin(phase) + .41 * sin(2.01 * phase)
                       + .22 * sin(3 * phase))) * exp(-19 * t)


def kick(t, _f):
    return sin(tau * (47 * t + 1.6 * (1 - exp(-45 * t)))) * exp(-22 * t)


def render():
    tracks = {name: array("f", [0]) * FRAMES for name in
              ("lead", "bass", "drums", "guitar", "reinforcement", "pulse")}
    rng = Random(116)
    for bar, motif in enumerate(ARRANGEMENT):
        root, voicing, tune = SCORE[motif]
        at = bar * BAR
        for index, note in enumerate(tune):
            when = at + (index * .5 + (.065 if index % 2 else 0)) * BAR / 4
            if note is not None:
                place(tracks["lead"], when, .225, lead, .148, note)
                place(tracks["lead"], when + .19, .18, lead, .032, note)
                if 18 <= bar < 26 or bar >= 30:
                    place(tracks["reinforcement"], when, .25, lead, .070, note + 12)
        for step, distance in ((0, 0), (3, 0), (6, 7), (8, 12), (11, 0), (14, 7)):
            place(tracks["bass"], at + BAR * step / 16, .20, bass, .175, root + distance)
        for step in (2, 7, 10, 15):
            for string, note in enumerate(voicing):
                place(tracks["guitar"], at + BAR * step / 16 + .003 * string,
                      .17, guitar, .026, note)
        kick_steps = (0, 6, 8, 11) if bar % 4 != 3 else (0, 6, 8, 13)
        for step in kick_steps:
            place(tracks["drums"], at + BAR * step / 16, .18, kick, .205)
        for step in (4, 12):
            place(tracks["drums"], at + BAR * step / 16, .135,
                  lambda t, _: (.68 * rng.uniform(-1, 1) + .32 * sin(tau * 172 * t))
                  * exp(-27 * t), .17)
        for step in range(0, 16, 2):
            place(tracks["drums"], at + BAR * step / 16, .085,
                  lambda t, _: rng.uniform(-1, 1) * exp(-63 * t),
                  .057 if step % 4 else .035)
        for step in (3, 7, 10, 14):
            place(tracks["reinforcement"], at + BAR * step / 16, .12,
                  lambda t, _: (.60 * rng.uniform(-1, 1) + .40 * sin(tau * 266 * t))
                  * exp(-34 * t), .105)
        for step, gain in ((0, .19), (1.35, .12), (8, .19), (9.35, .12)):
            place(tracks["pulse"], at + BAR * step / 16, .23, kick, gain)
    # Distant station traffic and machinery, with an eight-second matched loop.
    air = array("f")
    breeze = 0.0
    for frame in range(RATE * 8):
        t = frame / RATE
        breeze = .94 * breeze + .06 * rng.uniform(-1, 1)
        envelope = sin(tau * t / 16) ** 2
        air.append(envelope * (.06 * breeze + .012 * sin(tau * 74 * t + 3 * envelope)))
    tracks["ambience"] = air
    return tracks


def save_ogg(name, track):
    pcm = array("h", (round(32767 * sample) for sample in track))
    if sys.byteorder == "big":
        pcm.byteswap()
    output = Path(__file__).with_name(f"station_{name}.ogg")
    with subprocess.Popen(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "s16le",
         "-ar", str(RATE), "-ac", "1", "-i", "pipe:0", "-c:a", "vorbis", "-strict", "experimental", "-ac", "2",
         "-q:a", "4", str(output)], stdin=subprocess.PIPE
    ) as encoder:
        encoder.communicate(pcm.tobytes())
        if encoder.returncode:
            raise RuntimeError(f"FFmpeg failed encoding {name}")


if __name__ == "__main__":
    for part, samples in render().items():
        save_ogg(part, samples)
