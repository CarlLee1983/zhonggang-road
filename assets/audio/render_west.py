"""Build the western chapters, outlet and credits with Python 3 and FFmpeg.

Run without arguments to rebuild everything, or pass a stop prefix or "ending".
Stems share a sixteenth-note grid and exactly the same number of frames.
"""
from dataclasses import dataclass
from math import exp, sin, tanh, tau
from random import Random
import sys

from render_night_district import (
    PARTS, RATE, Track, bass, brass, electric_piano, guitar, heartbeat, kick,
    percussion, string,
)
from render_station import SCORE as STATION
from render_night_district import CITY as NIGHT


@dataclass(frozen=True)
class Chapter:
    street: str
    rest: str
    boss: str
    tempo: tuple
    tonic: int
    # Bass degree and upper chord intervals, followed by syncopated melody
    # events (sixteenth offset, semitones above tonic, duration).
    harmony: tuple
    hook: tuple
    answer: tuple
    rhythm: tuple


CHAPTERS = (
    # Seventh district: sub, gated chords and four-on-the-floor.
    Chapter("mitsukoshi", "top_city", "skater", (126, 84, 138), 65,
            ((0, 3, 7, 10), (8, 4, 7, 11), (3, 4, 7, 9), (10, 4, 7, 10)),
            (((0, 12, 3), (4, 7, 2), (7, 3, 2), (10, 7, 4), (15, 10, 1)),
             ((2, 12, 4), (8, 15, 2), (11, 14, 2), (14, 12, 2)),
             ((0, 10, 2), (3, 12, 2), (6, 15, 3), (10, 17, 5)),
             ((0, 15, 4), (6, 14, 3), (11, 10, 2), (14, 7, 2))),
            (((0, 19, 8), (10, 15, 4)), ((1, 17, 7), (10, 12, 3), (14, 10, 2)),
             ((0, 15, 8), (9, 19, 2), (12, 22, 4)), ((0, 17, 7), (10, 15, 2), (13, 10, 3))),
            (0, 4, 8, 12)),
    # Chaoma: octave motor bass and an urgent E-minor guitar hook.
    Chapter("chaoma", "chaoma_crossing", "mechanic", (154, 96, 158), 64,
            ((0, 3, 7, 9), (2, 3, 7, 10), (5, 4, 7, 11), (7, 4, 7, 10)),
            (((0, 3, 2), (3, 3, 2), (6, 2, 1), (8, 0, 2), (11, 2, 1), (13, 3, 3)),
             ((0, 5, 3), (4, 9, 2), (7, 12, 4), (12, 9, 4)),
             ((0, 9, 2), (3, 12, 2), (6, 16, 6), (13, 12, 3)),
             ((0, 11, 2), (3, 7, 2), (6, 14, 4), (11, 11, 2), (14, 7, 2))),
            (((0, 16, 8), (10, 19, 2), (13, 21, 3)), ((0, 17, 5), (7, 14, 2), (10, 9, 5)),
             ((0, 12, 2), (3, 16, 3), (8, 24, 8)), ((0, 23, 3), (6, 19, 3), (11, 14, 5))),
            (0, 3, 8, 10, 14)),
    # Tung Hai: shadowy detuned oscillators and a deliberately half-time pocket.
    Chapter("chengching", "veterans", "boxer", (112, 76, 122), 60,
            ((0, 3, 7, 14), (8, 4, 7, 11), (5, 3, 7, 10), (7, 4, 7, 13)),
            (((0, 0, 7), (9, 7, 3), (13, 2, 3)), ((0, 3, 7), (10, 12, 6)),
             ((0, 5, 5), (6, 8, 3), (10, 12, 6)), ((0, 11, 5), (8, 7, 3), (12, 1, 4))),
            (((0, 12, 7), (10, 15, 5)), ((0, 20, 8), (11, 19, 4)),
             ((0, 17, 8), (12, 15, 3)), ((0, 14, 5), (8, 11, 6))),
            (0, 6, 11)),
    # Dadu: pentatonic reed line rises over rolling rock drums.
    Chapter("tunghai_market", "metropolitan", "wind_spirit", (132, 88, 140), 69,
            ((0, 4, 7, 9), (5, 4, 7, 9), (2, 3, 7, 10), (7, 5, 7, 10)),
            (((0, 4, 3), (4, 7, 2), (7, 9, 5), (13, 7, 3)),
             ((0, 4, 3), (4, 7, 3), (8, 12, 8)),
             ((0, 9, 2), (3, 14, 3), (7, 16, 6), (14, 14, 2)),
             ((0, 19, 6), (8, 16, 3), (12, 14, 3))),
            (((0, 12, 6), (8, 16, 3), (12, 19, 4)), ((0, 21, 8), (10, 19, 5)),
             ((0, 14, 3), (4, 16, 3), (8, 24, 8)), ((0, 21, 6), (8, 19, 4), (13, 14, 3))),
            (0, 7, 8, 11, 14)),
    # Coast: spring-like guitar doubles and a brisk snare backbeat.
    Chapter("providence", "shalu", "captain", (144, 92, 152), 58,
            ((0, 4, 7, 9), (9, 3, 7, 10), (2, 3, 7, 9), (7, 4, 7, 10)),
            (((0, 12, 2), (3, 7, 2), (6, 12, 2), (8, 16, 3), (12, 14, 3)),
             ((0, 12, 2), (3, 9, 2), (6, 12, 2), (8, 16, 3), (13, 21, 3)),
             ((0, 17, 2), (3, 14, 2), (6, 9, 2), (9, 14, 7)),
             ((0, 11, 4), (6, 14, 3), (10, 17, 3), (14, 19, 2))),
            (((0, 24, 2), (3, 21, 2), (6, 19, 2), (9, 16, 6)), ((0, 21, 5), (8, 16, 3), (13, 12, 3)),
             ((0, 14, 2), (3, 17, 2), (6, 21, 2), (8, 26, 7)), ((0, 23, 5), (8, 19, 3), (13, 14, 3))),
            (0, 6, 8, 10, 15)),
    # Port: distorted pedal tones, metallic offbeats, and rising strings.
    Chapter("port_gate", "warehouse", "crane", (124, 80, 136), 67,
            ((0, 3, 7, 9), (8, 4, 7, 11), (3, 4, 7, 9), (7, 4, 7, 13)),
            (((0, 0, 7), (8, 7, 2), (11, 12, 5)), ((0, 8, 5), (6, 12, 3), (11, 15, 5)),
             ((0, 15, 2), (3, 19, 2), (6, 22, 6), (13, 19, 3)),
             ((0, 19, 5), (6, 14, 3), (10, 11, 6))),
            (((0, 19, 5), (6, 22, 3), (10, 24, 6)), ((0, 20, 5), (7, 19, 3), (11, 15, 5)),
             ((0, 19, 4), (5, 22, 3), (9, 27, 7)), ((0, 26, 4), (5, 23, 3), (9, 19, 6))),
            (0, 3, 6, 8, 13, 15)),
)

# Outlet: a bright gated lead skips across a four-on-the-floor house rhythm.
OUTLET = Chapter(
    "outlet", "", "", (128,), 59,
    ((0, 3, 7, 14), (8, 4, 7, 11), (3, 4, 7, 9), (7, 4, 7, 10)),
    (((1, 19, 2), (4, 14, 2), (7, 15, 3), (12, 14, 3)),
     ((0, 15, 2), (3, 19, 3), (7, 22, 2), (11, 19, 2), (14, 15, 2)),
     ((2, 14, 2), (6, 17, 3), (10, 21, 2), (13, 17, 3)),
     ((0, 15, 2), (4, 11, 4), (9, 14, 2), (12, 11, 3))),
    (((0, 24, 3), (6, 22, 3), (12, 19, 4)),
     ((0, 20, 3), (5, 19, 3), (10, 15, 5)),
     ((0, 17, 2), (4, 21, 2), (8, 26, 5), (14, 24, 2)),
     ((0, 23, 4), (6, 21, 3), (11, 18, 2), (14, 14, 2))),
    (0, 4, 8, 12),
)

# Each section orders chord degrees, keeping the chapter motif present through
# quieter development before the high answer and the return of the main hook.
FORM = (0, 1, 2, 3, 0, 1, 2, 3,
        0, 1, 2, 3, 2, 1, 0, 3,
        0, 1, 2, 3, 2, 1, 2, 3,
        0, 1, 2, 3, 0, 2, 1, 3,
        0, 1, 2, 3, 2, 1, 0, 3, 0, 1, 2, 3)
# All bosses present the shared repeated tonic/tritone/falling semitone.
RIVAL = ((0, 0, 2), (3, 0, 2), (7, 6, 2), (10, 5, 3), (14, 0, 2))
RIVAL_ANSWERS = (
    ((0, 12, 2), (3, 6, 2), (6, 7, 2), (9, 13, 2), (13, 12, 3)),
    ((0, 0, 2), (2, 0, 2), (4, 3, 2), (7, 6, 4), (13, 3, 3)),
    ((0, 5, 5), (6, 3, 2), (10, 1, 2), (13, 0, 3)),
    ((0, 7, 5), (6, 13, 3), (10, 12, 5)),
    ((0, 12, 3), (4, 15, 2), (8, 18, 2), (11, 17, 5)),
    ((0, 0, 5), (6, 13, 3), (10, 12, 2), (13, 6, 3)),
)


def gated(t, p):
    return (.64 * sin(p) + .21 * sin(p * 3) + .11 * sin(p * 5)
            + .12 * sin(p * 1.006)) * exp(-2.1 * t)


def overdrive(t, p):
    return tanh(1.7 * (sin(p) + .51 * sin(p * 2) + .24 * sin(p * 3))) * exp(-2.3 * t)


def shadow(t, p):
    return (.64 * sin(p) + .28 * sin(p * .996) + .14 * sin(p * 2.009)
            + .065 * sin(p * 4.03)) * exp(-.7 * t)


def reed(t, p):
    bend = .35 * sin(tau * 5.8 * t) * min(1, t * 18) - .5 * exp(-31 * t)
    return (.74 * sin(p + bend) + .2 * sin(2 * p + bend) + .12 * sin(3 * p)) * exp(-1.8 * t)


def surf(t, p):
    return (.55 * sin(p) + .38 * sin(2 * p) + .26 * sin(3 * p)
            + .15 * sin(5 * p)) * exp(-5.8 * t) * (.83 + .17 * sin(tau * 8 * t))


def metal(t, p):
    return (.51 * sin(p) + .28 * sin(2.41 * p) + .12 * sin(4.03 * p)) * exp(-7.5 * t)


LEADS = (gated, overdrive, shadow, reed, surf, brass)
COLORS = (gated, overdrive, electric_piano, reed, surf, metal)
REST_LEADS = (electric_piano, guitar, shadow, reed, surf, electric_piano)


def melody(track, at, step, events, tonic, voice, gain, pan=0, trail=None):
    for offset, pitch, length in events:
        when = at + offset * step
        track.add(when, length * step, voice, gain, tonic + pitch, pan)
        if trail:
            track.add(when + 2.75 * step, length * step, trail, gain * .20, tonic + pitch, .62)


def voicing(track, at, length, root, intervals, voice, gain):
    for n, interval in enumerate(intervals):
        track.add(at + .008 * n, length, voice, gain, root + interval,
                  (-.63, .48, -.35, .62)[n], .021, .045)


def battle(chapter, style, boss):
    step = 15 / chapter.tempo[2 if boss else 0]
    bars = (36, 44, 36, 36, 40, 36)[style]
    tracks = {part: Track(bars * 16 * step) for part in PARTS}
    lead, low, drums, rhythm, reinforce, pulse = tracks.values()
    station = Track(bars * 16 * step) if boss and style == 5 else None
    rng = Random(chapter.boss if boss else chapter.street)
    snares = [percussion(n, "clap", .19) for n in range(4)]
    hats = [percussion(n, "hat", .11) for n in range(4)]
    for bar, chord_id in enumerate(FORM[:bars]):
        at = bar * 16 * step
        section = bar // 8
        degree, *chord = chapter.harmony[chord_id]
        notes = chapter.answer[chord_id] if section in (2, 4) else chapter.hook[chord_id]
        tonic = chapter.tonic
        if boss and section in (0, 1, 3):
            notes = RIVAL if bar % 4 == 0 else RIVAL_ANSWERS[style] if bar % 4 != 2 else notes
            if bar % 4 < 2:
                degree = 0
                chord = [3, 7, 10] if bar % 4 == 0 else [3, 6, 10]
                tonic -= 12 if style in (1, 2, 5) else 0
        voice = LEADS[style]
        melody(lead, at, step, notes, tonic, voice,
               (.27, .19, .27, .26, .23, .23)[style], -.16,
               string if style in (2, 3, 5) else voice)
        voicing(lead, at, 15.5 * step, chapter.tonic + degree - 12, chord,
                string if style != 0 else shadow, .042 if section != 1 else .029)

        bass_pattern = ((0, 0, 3), (4, 0, 2), (7, 12, 1), (8, 0, 3), (12, 7, 2), (15, 0, 1))
        if style in (1, 4, 5):
            bass_pattern = ((0, 0, 2), (3, 0, 1), (5, 0, 2), (7, 7, 1), (8, 0, 2),
                            (11, 12, 1), (13, 0, 2), (15, 7, 1))
        elif style == 2:
            bass_pattern = ((0, 0, 5), (6, 0, 3), (11, 7, 4))
        for offset, interval, length in bass_pattern:
            low.add(at + offset * step, length * step, bass, .27,
                    chapter.tonic - 24 + degree + interval)

        for offset in chapter.rhythm:
            drums.add(at + offset * step, .19, kick, .26 if offset in (0, 8) else .18)
        for offset in ((8,) if style == 2 and not boss else (4, 12)):
            drums.mix(at + offset * step, rng.choice(snares), .22, .06)
        for offset in range(0, 16, 2 if style != 2 else 4):
            drums.mix(at + offset * step, rng.choice(hats), .11 if offset % 4 == 2 else .061, -.47)
        if bar % 4 == 3:
            for offset in (13, 14, 15):
                drums.mix(at + offset * step, rng.choice(snares), .12, (offset - 14) * .4)

        for offset in ((2, 6, 10, 14) if style in (0, 4) else (0, 5, 8, 13)):
            voicing(rhythm, at + offset * step, 1.6 * step, chapter.tonic + degree - 12,
                    chord[:3], COLORS[style], .09)
        for offset in (0, 8, 14):
            reinforce.mix(at + offset * step, rng.choice(snares), .14, .45)
        melody(reinforce, at, step, notes, tonic + 12, COLORS[style], .13, .42)
        pulse.add(at, .32, heartbeat, .27)
        pulse.add(at + 2 * step, .24, heartbeat, .19)
        pulse.add(at + 8 * step, .32, heartbeat, .25)
        pulse.add(at + 10 * step, .22, heartbeat, .17)
        if station:
            # The original station melody and harmony take over in tier three.
            index = bar % 8 + (8 if section in (2, 4) else 0)
            root, chord, notes = STATION[index]
            station_notes = tuple((2 * n, note - 67, 1.8) for n, note in
                                  enumerate(notes) if note is not None)
            melody(station, at, step, station_notes, 67 if section < 2 else 79, brass, .29, .06, string)
            voicing(station, at, 15.6 * step, 0, chord, string, .056)
            for offset in (0, 3, 8, 13):
                station.add(at + offset * step, 2.5 * step, overdrive, .14, root - 5, -.44)
                station.add(at + offset * step, 2.2 * step, bass, .21, root - 12)
    if station:
        tracks["station_theme"] = station
    return tracks


def supply(chapter, style):
    step = 15 / chapter.tempo[1]
    track = Track(24 * 16 * step)
    for bar, chord_id in enumerate(FORM[:24]):
        at = bar * 16 * step
        degree, *chord = chapter.harmony[chord_id]
        root = chapter.tonic + degree
        notes = chapter.answer[chord_id] if bar >= 16 else chapter.hook[chord_id]
        melody(track, at, step, notes, chapter.tonic, REST_LEADS[style], .20, -.19, electric_piano)
        voicing(track, at, 15.7 * step, root - 12, chord, string, .05)
        for n, offset in enumerate((0, 3, 6, 9, 12, 14)):
            track.add(at + offset * step, 2.7 * step, guitar, .065,
                      root + chord[n % 3] - 12, .40)
        track.add(at, 14 * step, bass, .113, root - 24)
        track.add(at + 4 * step, .17, kick, .055)
    return track


def ambience(name, style, location):
    track = Track(9)
    rng = Random(name)
    # The low filtered bed describes traffic, ventilation, trees or breaking surf.
    depth = (.22, .37, .12, .33, .43, .27)[style]
    low = 0.0
    samples = []
    for i in range(track.frames):
        t = i / RATE
        low = .96 * low + .04 * rng.uniform(-1, 1)
        swell = .28 + .27 * sin(tau * t / 3 + location) + .12 * sin(tau * t / 1.8)
        hum = .006 * sin(tau * (45 + style * 5) * t) * (swell + .4)
        samples.append((low * depth * swell + hum) * min(1, t * 8, (9 - t) * 8))
    track.mix(0, samples, .72, .20)
    if style in (0, 1, 2, 5):
        voice = metal if style == 5 else shadow
        for offset, note in ((1.27, 39), (4.22, 45), (6.63, 41)):
            track.add(offset + .15 * location, .79, voice, .028, note + style * 2, -.45, .14, .20)
    else:
        for offset, note in ((1.27, 84), (2.1, 86), (5.8, 81), (6.12, 88)):
            track.add(offset + .16 * location, .19, reed, .015, note, -.4, .024, .08)
    return track


def fanfare(chapter, style, won):
    length = 3 if won and style == 5 else 1.55 if won else 1.50
    track = Track(length)
    if won:
        intervals = (0, 4, 7, 12) if style != 5 else (0, 2, 4, 7, 12)
        times = (0, .21, .48, .73) if style != 5 else (0, .32, .68, 1.1, 1.58)
    else:
        intervals = (0, 0, 6, 5)
        times = ((0, .22, .58, .94), (0, .16, .42, .74), (0, .33, .70, 1.02),
                 (0, .46, .76, .97), (0, .28, .50, 1.05), (0, .34, .72, 1.08))[style]
    for i, (at, pitch) in enumerate(zip(times, intervals)):
        note = chapter.tonic + pitch
        duration = min(length - at, .32 if i < len(times) - 1 else 1.4)
        track.add(at, duration, REST_LEADS[style] if won else LEADS[style], .29, note, -.27)
        track.add(at, duration, brass if won else metal, .135, note - 12, .36)
        track.add(at, .16, kick, .22 if i == 0 else .10)
    if won and style == 5:
        voicing(track, 1.1, 1.83, chapter.tonic - 12, (0, 4, 7, 14), string, .111)
    return track


def credits(coda):
    # 36 bars at 84 BPM = 102.86 seconds. The quieter coda repeats the
    # station's opening sentence and its response without returning to credits.
    step = 15 / 84
    bars = 8 if coda else 36
    track = Track(bars * 16 * step)
    for bar in range(bars):
        at = bar * 16 * step
        if coda or bar < 4 or bar >= 28:
            index = bar if bar < 4 else (bar - 28) % 8 if not coda else bar % 8
            root, chord, notes = STATION[index]
            events = tuple((2 * i, note - 67, 1.9) for i, note in enumerate(notes) if note is not None)
            tonic, voice = 67, electric_piano
        elif bar < 8:
            root, chord, notes = NIGHT[bar - 4]
            events = tuple((offset, midi - 62, length) for offset, midi, length in notes)
            tonic, voice = 62, brass
        else:
            # Each western chapter gets its own register, harmony, hook and
            # signature instrument, joined by the same warm acoustic bed.
            style = min(5, (bar - 8) // 3)
            chapter = CHAPTERS[style]
            chord_id = (bar - 8) % 3
            degree, *chord = chapter.harmony[chord_id]
            tonic = chapter.tonic
            root = tonic + degree - 24
            chord = [tonic + degree + interval - 12 for interval in chord]
            events, voice = chapter.hook[chord_id], LEADS[style]
        melody(track, at, step, events, tonic, voice, .19 if coda else .23, -.23, electric_piano)
        voicing(track, at, 15.8 * step, 0, chord, string, .061)
        track.add(at, 14 * step, bass, .13, root)
        for offset, n in ((0, 0), (3, 1), (6, -1), (9, 1), (12, 0), (14, -1)):
            track.add(at + offset * step, 2.4 * step, guitar, .10, chord[n], .41)
        if not coda and bar < bars - 2:
            track.add(at, .24, kick, .088)
            track.mix(at + 8 * step, percussion(bar % 4, "brush", .16), .13, .39)
    return track


def render_stop(chapter, style, name, location):
    tracks = {"score": supply(chapter, style)} if location == 1 else battle(chapter, style, location == 2)
    tracks["ambience"] = ambience(name, style, location)
    if location == 2:
        tracks["intro"] = fanfare(chapter, style, False)
        tracks["victory"] = fanfare(chapter, style, True)
    for part, track in tracks.items():
        track.save(f"{name}_{part}")


if __name__ == "__main__":
    requested = set(sys.argv[1:])
    for style, chapter in enumerate(CHAPTERS):
        for location, name in enumerate((chapter.street, chapter.rest, chapter.boss)):
            if not requested or name in requested:
                render_stop(chapter, style, name, location)
    if not requested or OUTLET.street in requested:
        render_stop(OUTLET, 0, OUTLET.street, 0)
    if not requested or "ending" in requested:
        credits(False).save("ending_score")
        credits(True).save("ending_coda")
