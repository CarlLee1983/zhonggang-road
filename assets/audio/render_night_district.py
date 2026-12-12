"""Render chapter two's original instrument stems with Python 3 and FFmpeg.

Pass sogo, dinghe, or executive to rebuild only that stop.
"""

from array import array
from functools import lru_cache
from math import cos, exp, pi, sin, tau
from pathlib import Path
from random import Random
import subprocess
import sys

RATE = 24000
PARTS = ("lead", "bass", "drums", "guitar", "reinforcement", "pulse")

# Chord voicings sit just under the hook. Melody events give the sixteenth-note
# offset, MIDI pitch, and duration in sixteenths.
CITY = (
    (38, (54, 57, 61, 64), ((0, 69, 2), (3, 71, 2), (6, 69, 2), (9, 76, 3), (13, 74, 2))),
    (35, (54, 57, 61, 62), ((0, 73, 4), (6, 69, 3), (11, 66, 2), (14, 69, 2))),
    (43, (54, 57, 59, 62), ((2, 71, 3), (6, 74, 2), (9, 76, 4), (14, 81, 2))),
    (45, (55, 59, 61, 66), ((0, 78, 5), (7, 76, 2), (10, 73, 2), (13, 69, 3))),
    (42, (52, 57, 61, 64), ((2, 73, 2), (5, 76, 2), (8, 78, 6), (15, 76, 1))),
    (35, (51, 55, 57, 62), ((0, 74, 6), (8, 71, 2), (11, 69, 2), (14, 67, 2))),
    (40, (55, 59, 62, 66), ((0, 66, 2), (3, 67, 2), (6, 69, 2), (9, 71, 3), (13, 74, 2))),
    (45, (55, 59, 61, 65), ((0, 77, 3), (4, 76, 2), (7, 73, 3), (12, 69, 3))),
    (47, (54, 61, 62, 69), ((0, 81, 6), (7, 78, 2), (10, 76, 4), (15, 74, 1))),
    (45, (55, 59, 62, 66), ((0, 74, 5), (6, 71, 2), (9, 69, 3), (14, 66, 2))),
    (43, (54, 57, 59, 62), ((1, 67, 2), (4, 69, 2), (8, 71, 5), (15, 74, 1))),
    (42, (57, 61, 62, 64), ((0, 76, 5), (8, 74, 2), (11, 73, 3))),
    (40, (55, 59, 62, 66), ((0, 79, 4), (5, 78, 2), (8, 74, 3), (13, 71, 2))),
    (43, (55, 58, 61, 64), ((0, 73, 3), (5, 70, 2), (8, 67, 3), (13, 69, 3))),
    (38, (54, 57, 61, 64), ((0, 74, 6), (9, 78, 3), (14, 76, 2))),
    (45, (55, 59, 61, 66), ((0, 76, 3), (4, 73, 3), (9, 71, 2), (12, 69, 3))),
)

# A tritone and a falling semitone recall the Old City bosses' shared motif.
BOSS = (
    (42, (52, 57, 61, 64), ((0, 66, 2), (3, 66, 2), (7, 72, 2), (10, 71, 3), (14, 66, 2))),
    (42, (50, 57, 61, 64), ((1, 69, 2), (4, 73, 3), (10, 76, 2), (13, 73, 2))),
    (45, (55, 61, 64, 71), ((0, 81, 2), (3, 76, 2), (6, 73, 3), (12, 71, 3))),
    (37, (53, 59, 62, 68), ((0, 68, 2), (3, 67, 2), (7, 65, 3), (12, 61, 3))),
    (38, (54, 57, 61, 64), ((0, 74, 3), (5, 76, 2), (8, 78, 4), (14, 81, 2))),
    (40, (56, 62, 64, 69), ((0, 80, 4), (6, 76, 2), (9, 74, 3), (14, 71, 2))),
    (35, (54, 57, 61, 62), ((0, 73, 3), (4, 74, 2), (8, 78, 4), (14, 76, 2))),
    (37, (53, 59, 63, 69), ((0, 73, 3), (5, 71, 2), (9, 69, 2), (12, 65, 3))),
    (42, (54, 59, 61, 69), ((2, 78, 2), (5, 78, 2), (8, 84, 2), (11, 83, 3), (15, 81, 1))),
    (45, (55, 59, 61, 66), ((0, 81, 4), (6, 78, 2), (9, 76, 2), (12, 73, 3))),
    (38, (54, 57, 61, 64), ((1, 76, 2), (4, 78, 3), (9, 81, 3), (13, 78, 2))),
    (37, (53, 59, 62, 68), ((0, 77, 4), (6, 76, 2), (9, 74, 2), (13, 73, 3))),
)

SOGO_FORM = (0, 1, 2, 3, 0, 1, 6, 7, 0, 1, 2, 3, 4, 5, 6, 7,
             8, 9, 10, 11, 12, 13, 14, 15, 0, 1, 2, 3, 4, 5, 12, 7, 8, 9, 14, 15)
DINGHE_FORM = (0, 1, 2, 3, 6, 7, 0, 1, 8, 9, 10, 11, 12, 13, 14, 15,
                0, 1, 4, 5, 6, 7, 14, 15)
EXECUTIVE_FORM = (0, 1, 2, 3, 0, 1, 2, 7, 0, 1, 2, 3, 4, 5, 6, 7,
                  8, 9, 10, 11, 8, 9, 6, 7, 4, 5, 6, 7, 0, 1, 2, 3, 8, 9, 10, 11, 0, 1, 6, 7)
BPM = {"sogo": 114, "dinghe": 86, "executive": 126}


def electric_piano(t, phase):
    tine = sin(phase + 1.35 * exp(-8 * t) * sin(phase * 2))
    return .80 * tine * exp(-2.55 * t) + .20 * sin(phase * 4.001) * exp(-16 * t)


def brass(t, phase):
    phase += .18 * sin(tau * 5.5 * t) * min(1, t * 8)
    return (.57 * sin(phase) + .31 * sin(phase * 2 + .4)
            + .18 * sin(phase * 3 + .2) + .08 * sin(phase * 5)) * exp(-2.2 * t)


def string(t, phase):
    chorus = .65 * sin(phase) + .35 * sin(phase * 1.003)
    return (.65 * chorus + .20 * sin(phase * 2) + .13 * sin(phase * 3)) * exp(-.75 * t)


def bass(t, phase):
    return (.74 * sin(phase) + .26 * sin(phase * 2 + .7) * exp(-8 * t)
            + .16 * sin(phase * 3 + 1) * exp(-18 * t)) * exp(-2.5 * t)


def guitar(t, phase):
    return (.57 * sin(phase) + .47 * sin(phase * 2) * exp(-13 * t)
            + .27 * sin(phase * 3) + .12 * sin(phase * 5)
            + .08 * sin(phase * 8.01)) * exp(-16 * t)


def kick(t, _phase):
    return sin(tau * (49 * t + 1.72 * (1 - exp(-46 * t)))) * exp(-19 * t)


def heartbeat(t, _phase):
    return sin(tau * (38 * t + .48 * (1 - exp(-25 * t)))) * exp(-21 * t)


@lru_cache(maxsize=512)
def instrument(voice, frames, midi, attack, release):
    frequency = tau * 440 * 2 ** ((midi - 69) / 12)
    return array("f", (
        voice(i / RATE, frequency * i / RATE)
        * min(1, i / attack, (frames - 1 - i) / release)
        for i in range(frames)
    ))


class Track:
    def __init__(self, seconds):
        self.frames = round(seconds * RATE)
        self.left = array("f", [0]) * self.frames
        self.right = array("f", [0]) * self.frames

    def add(self, at, duration, voice, gain, midi=60, pan=0, attack=.005, release=.024):
        samples = instrument(voice, round(duration * RATE), midi,
                             round(attack * RATE), round(release * RATE))
        self.mix(at, samples, gain, pan)

    def mix(self, at, samples, gain, pan):
        start = round(at * RATE)
        angle = (pan + 1) * pi / 4
        left, right = gain * cos(angle), gain * sin(angle)
        for i, sample in enumerate(samples):
            frame = (start + i) % self.frames
            self.left[frame] += left * sample
            self.right[frame] += right * sample

    def save(self, name):
        pcm = array("h")
        for left, right in zip(self.left, self.right):
            pcm.append(round(32767 * left))
            pcm.append(round(32767 * right))
        if sys.byteorder == "big":
            pcm.byteswap()
        output = Path(__file__).with_name(f"{name}.ogg")
        subprocess.run(
            ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "s16le",
             "-ar", str(RATE), "-ac", "2", "-i", "pipe:0", "-c:a", "vorbis",
             "-strict", "experimental", "-q:a", "3", str(output)],
            input=pcm.tobytes(), check=True,
        )


def percussion(seed, kind, duration):
    rng = Random(seed)
    result = array("f")
    last = 0
    for i in range(round(duration * RATE)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        bright = noise - last
        last = .66 * last + .34 * noise
        if kind == "clap":
            bursts = sum(exp(-110 * (t - at)) for at in (0, .011, .021) if t >= at)
            sample = .52 * bright * (.47 * bursts + .53 * exp(-27 * t))
            sample += .34 * sin(tau * 173 * t) * exp(-38 * t)
        elif kind == "brush":
            sample = .58 * bright * exp(-17 * t)
        else:
            sample = .70 * bright * exp(-45 * t)
        result.append(sample * min(1, 700 * t, 190 * (duration - t)))
    return result


def render_battle(stop, bars, form):
    boss = stop == "executive"
    step = 15 / BPM[stop]
    tracks = {part: Track(len(form) * 16 * step) for part in PARTS}
    lead, low, drums, rhythm, backing, pulse = tracks.values()
    rng = Random(stop)
    clap = [percussion(i, "clap", .16) for i in range(3)]
    cymbal = [percussion(i, "hat", .15) for i in range(4)]
    for bar, phrase in enumerate(form):
        root, chord, notes = bars[phrase]
        at = bar * 16 * step

        # Spacious first pass, higher-answer section with strings, then a return
        # with the original hook and a closing pickup back to the first bar.
        for offset, note, length in notes:
            when = at + (offset + .11 * (offset % 2)) * step
            lead.add(when, length * step, brass if boss else electric_piano, .235, note, -.12)
            lead.add(when + .027, length * step, string, .055, note, .58, .028)
            lead.add(when + 3 * step, length * step, electric_piano, .034, note, .64)
        for i, note in enumerate(chord):
            lead.add(at + i * .011, 15.7 * step, string if bar >= 16 else electric_piano,
                     .041, note, (-.52, .43, -.28, .62)[i], .05, .12)

        bassline = ((0, 0, 2.7), (3, 12, .8), (5, 0, 2), (8, 0, 2.2),
                    (11, 7, .85), (13, 12, .8), (15, 7, .8))
        if bar % 4 == 3:
            bassline = bassline[:-2] + ((13, 10, .8), (14, 11, .75), (15, 12, .78))
        for offset, transpose, length in bassline:
            low.add(at + offset * step, length * step, bass, .25 if offset in (0, 8) else .19,
                    root + transpose, release=.025)

        for offset in (0, 4, 8, 12):
            drums.add(at + offset * step, .24, kick, .28 if offset == 0 else .25)
        for offset in (4, 12):
            drums.mix(at + offset * step + .009, rng.choice(clap), .21, .08)
        for offset in (0, 2, 4, 6, 8, 10, 12, 14):
            drums.mix(at + offset * step + .012, rng.choice(cymbal),
                      .10 if offset % 4 == 2 else .041, -.46 if offset < 8 else .42)
        if bar % 4 == 3:
            for offset in (13, 14, 15):
                drums.mix(at + offset * step, rng.choice(clap), .10, (offset - 14) * .35)

        for offset, gain in ((2, .104), (5, .066), (7, .045), (10, .097), (14, .079)):
            for i, note in enumerate(chord):
                rhythm.add(at + offset * step + .005 * i, .155, guitar, gain,
                           note, (-.80, -.35, .35, .73)[i])

        accents = (0, 3, 6, 10, 14) if boss else (1, 6, 9, 15)
        for j, offset in enumerate(accents):
            for i, note in enumerate(chord[1:]):
                backing.add(at + offset * step + .008 * i, .19, brass,
                            .082 if j == 0 else .068, note + 12, (-.75, .32, .70)[i], .023)
            if boss:
                backing.add(at + offset * step, .17, guitar, .095, root + 12)
            backing.mix(at + offset * step, rng.choice(cymbal), .075, .60)
        for offset, gain in ((0, .23), (1.36, .14), (8, .23), (9.36, .14)):
            pulse.add(at + offset * step, .26, heartbeat, gain)
    return tracks


def render_supply():
    step = 15 / BPM["dinghe"]
    track = Track(len(DINGHE_FORM) * 16 * step)
    brush = [percussion(i, "brush", .19) for i in range(3)]
    for bar, phrase in enumerate(DINGHE_FORM):
        root, chord, melody = CITY[phrase]
        at = bar * 16 * step
        for offset, note, length in melody:
            when = at + (offset + .36 * (offset % 2)) * step
            track.add(when, (length + 1.3) * step, electric_piano, .19, note, -.24)
            track.add(when + 3 * step, length * step, electric_piano, .037, note, .62)
        for offset in (0, 7, 11):
            for i, note in enumerate(chord):
                track.add(at + offset * step + .018 * i, .65, electric_piano,
                          .058, note, (-.57, -.20, .38, .60)[i], .015, .08)
        for offset, note in ((0, root), (8, root + 12), (13, root + 7)):
            track.add(at + offset * step, .48, bass, .111, note)
        for beat in (4, 12):
            track.mix(at + beat * step, brush[(bar + beat) % 3], .08, .42)
        track.mix(at + 10 * step, brush[bar % 3], .037, -.38)
    return track


def ambience(stop):
    track = Track(12)
    rng = Random(stop)
    center = {"sogo": 56, "dinghe": 47, "executive": 62}[stop]
    left = right = 0
    for i in range(track.frames):
        t = i / RATE
        left = .989 * left + .011 * rng.uniform(-1, 1)
        right = .992 * right + .008 * rng.uniform(-1, 1)
        fade = min(1, t * 8, (12 - t) * 8)
        traffic = .34 + .33 * (1 + sin(tau * t / 6))
        texture = .010 * sin(tau * center * t + 3 * sin(tau * t / 12))
        track.left[i] = fade * (traffic * .28 * left + texture)
        track.right[i] = fade * (traffic * .28 * right + texture)
    return track


def executive_phrase(victory):
    track = Track(1.56 if victory else 1.5)
    if victory:
        hits = ((0, (66, 69, 74)), (.19, (69, 73, 76)), (.41, (71, 76, 78)), (.70, (66, 73, 76, 81)))
    else:
        hits = ((0, (42, 54, 66)), (.235, (42, 54, 66)), (.57, (48, 60, 72)), (.81, (47, 59, 71)))
    for at, chord in hits:
        duration = min(.68, track.frames / RATE - at)
        for i, note in enumerate(chord):
            track.add(at, duration, brass, .115, note, (i - 1) * .32, .015, .14)
            if victory:
                track.add(at + .018, duration - .018, electric_piano, .055, note, .52)
        track.add(at, .25, kick, .18)
    return track


def render(stop):
    if stop == "dinghe":
        yield "score", render_supply()
    else:
        bars, form = (CITY, SOGO_FORM) if stop == "sogo" else (BOSS, EXECUTIVE_FORM)
        yield from render_battle(stop, bars, form).items()
    yield "ambience", ambience(stop)
    if stop == "executive":
        yield "intro", executive_phrase(False)
        yield "victory", executive_phrase(True)


if __name__ == "__main__":
    for stop in sys.argv[1:] or BPM:
        if stop not in BPM:
            sys.exit(f"Unknown chapter two stop: {stop}")
        for part, track in render(stop):
            track.save(f"{stop}_{part}")
