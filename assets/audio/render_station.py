"""Render the original Old City score with Python 3 and FFmpeg."""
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


# The station ascent returns at every stop. Both bosses lead with the
# antagonist's repeated tonic and flat fifth before quoting the station motif in the bridge.
BATTLE_SCORES = {
    "plaza": (124, (0, 1, 4, 5, 8, 9, 13, 15), (
        (0, 2, 4, None, 7, None, 9, 7), (12, None, 9, 7, 4, 2, None, 7),
        (7, None, 9, None, 12, 14, None, 12), (9, 7, 4, None, 2, None, 4, None),
    )),
    "night_market": (112, (0, 5, 2, 3, 6, 13, 14, 7), (
        (0, 2, 4, None, 7, 9, 7, 4), (2, None, 4, 7, 9, None, 4, None),
        (4, 7, 9, 12, None, 9, 7, 4), (2, 4, None, 2, 0, 2, 0, None),
    )),
    # A chime in A minor answers the rising station motif with a falling phrase.
    "museum_plaza": (108, (5, 2, 6, 3, 5, 13, 6, 7), (
        (0, 3, 7, None, 10, 7, 3, None), (3, None, 7, 10, 15, None, 14, 10),
        (14, 10, 5, None, 2, 5, 10, None), (9, None, 5, 2, 0, 2, None, None),
    )),
    "market": (136, (0, 0, 2, 3, 0, 2, 5, 3), (
        (0, 0, None, 3, 0, None, 6, 5), (0, 0, 7, None, 10, 7, 6, None),
        (3, 3, None, 5, 3, None, 8, 5), (7, None, 10, 7, 6, 3, 1, None),
    )),
    "museum": (120, (2, 2, 9, 11, 2, 9, 6, 11), (
        (0, None, 0, 1, 7, None, 6, 1), (0, None, 12, 10, 7, 5, 1, None),
        (0, 0, None, 3, 6, 5, 3, None), (1, None, 7, 6, 3, 1, 0, None),
    )),
}
FORMS = (0, 1, 2, 3, 0, 1, 2, 3, 4, 5, 6, 7,
         4, 5, 6, 7, 0, 1, 4, 5, 2, 3, 6, 7,
         4, 5, 0, 1, 4, 5, 6, 7, 0, 1, 2, 3)
PARTS = ("lead", "bass", "drums", "guitar", "reinforcement", "pulse")


def arcade(t, f):
    phase = tau * f * t
    return tanh(1.5 * (sin(phase) + .28 * sin(3 * phase))) * exp(-5 * t)


def organ(t, f):
    phase = tau * (f * t + .22 * sin(tau * 5.7 * t))
    return (.66 * sin(phase) + .25 * sin(2 * phase) + .09 * sin(4 * phase)) * exp(-3.2 * t)


def bell(t, f):
    return (.78 * sin(tau * f * t) * exp(-6 * t)
            + .22 * sin(tau * 2.63 * f * t) * exp(-16 * t))


def gong(t, f):
    return (.55 * sin(tau * f * t) + .30 * sin(tau * 1.43 * f * t)
            + .15 * sin(tau * 2.38 * f * t)) * exp(-8 * t)


def battle_score(name):
    bpm, bars, phrases = BATTLE_SCORES[name]
    bar_time = 240 / bpm
    frames = round(len(FORMS) * bar_time * RATE)
    tracks = {name: array("f", [0]) * frames for name in PARTS}
    melody, color, tonic, bass_steps, kick_steps = {
        "plaza": (arcade, guitar, 67, (0, 3, 6, 8, 11, 15), (0, 4, 8, 12)),
        "night_market": (organ, gong, 67, (0, 6, 8, 10, 14), (0, 6, 8, 13)),
        "museum_plaza": (bell, gong, 69, (0, 4, 7, 8, 11, 14), (0, 7, 8, 14)),
        "market": (guitar, arcade, 55, (0, 2, 5, 8, 10, 13), (0, 3, 6, 8, 11, 14)),
        "museum": (organ, gong, 49, (0, 4, 7, 8, 12), (0, 7, 10)),
    }[name]
    boss = name in ("market", "museum")
    rng = Random(bpm)
    for index, form in enumerate(FORMS):
        at = index * bar_time
        step = bar_time / 16
        root, chord, station_phrase = SCORE[bars[form]]
        if boss:
            root = tonic - 12 + (0, 0, 3, 1, 0, 3, 6, 1)[form]
            chord = (root + 12, root + 19, root + (18 if form == 6 else 24))
        if form < 4:
            tune = phrases[form]
        elif boss and form >= 6:
            tune = phrases[form - 4]
        else:
            bridge = SCORE[form - 4][2] if boss else station_phrase
            tune = tuple(note - 67 if note is not None else None for note in bridge)
        for beat, note in enumerate(tune):
            if note is None:
                continue
            when = at + (2 * beat + (.24 if beat % 2 else 0)) * step
            note += tonic + (12 if boss and form >= 4 else 0)
            place(tracks["lead"], when, .24 if name != "museum" else .34, melody, .15, note)
            if form >= 4:
                place(tracks["lead"], when + 1.5 * step, .20, color, .035, note + 12)
            if boss or form >= 4:
                place(tracks["reinforcement"], when, .18, arcade, .07, note + 12)
        for beat, drum_step in enumerate(bass_steps):
            place(tracks["bass"], at + drum_step * step, .21, bass, .16,
                  root + (0, 0, 7, 0, 12, 7)[beat])
        for drum_step in kick_steps:
            place(tracks["drums"], at + drum_step * step, .16, kick, .16)
        for drum_step in (4, 12):
            place(tracks["drums"], at + drum_step * step, .14, gong, .08, 42)
            place(tracks["drums"], at + drum_step * step, .13,
                  lambda t, _: rng.uniform(-1, 1) * exp(-29 * t), .11)
        for drum_step in (2, 6, 10, 14):
            place(tracks["drums"], at + drum_step * step, .08,
                  lambda t, _: rng.uniform(-1, 1) * exp(-70 * t), .043)
        for color_step in (2, 7, 10, 15):
            for string, note in enumerate(chord):
                place(tracks["guitar"], at + step * color_step + .003 * string,
                      .21, color, .035, note)
        for rage_step in (1, 5, 9, 13):
            place(tracks["reinforcement"], at + step * rage_step, .14, kick, .12)
            if boss:
                place(tracks["reinforcement"], at + step * rage_step, .14, guitar, .085, root)
        for pulse_step, gain in ((0, .14), (1.35, .085), (8, .14), (9.35, .085)):
            place(tracks["pulse"], at + step * pulse_step, .22, kick, gain)
    return tracks


def rest_score(name):
    river = name == "river"
    bar_time = 240 / (82 if river else 90)
    track = array("f", [0]) * round(24 * bar_time * RATE)
    phrases = (0, 1, 2, 3, 0, 4, 5, 7, 8, 9, 10, 11,
               0, 1, 6, 7, 8, 12, 9, 13, 14, 5, 0, 15)
    for i, phrase in enumerate(phrases):
        root, chord, tune = SCORE[phrase]
        at = i * bar_time
        for beat, note in enumerate(tune):
            if note is not None and (beat % 2 == 0 or i % 4 == 2):
                place(track, at + beat * bar_time / 8, .47, bell if river else guitar, .125,
                      note if river else note - 12)
                if river:
                    place(track, at + beat * bar_time / 8 + .25, .35, bell, .030, note)
        for step, string in enumerate((0, 2, 1, 3, 2, 1)):
            place(track, at + step * bar_time / 6, .49, bell if river else organ, .035, chord[string])
        for beat in (0, .5):
            place(track, at + beat * bar_time, .54, bass, .10, root)
    return track


def ambience(name):
    track = array("f")
    rng = Random(name)
    slow = fast = 0.0
    for frame in range(RATE * 8):
        t = frame / RATE
        noise = rng.uniform(-1, 1)
        slow = .995 * slow + .005 * noise
        fast = .83 * fast + .17 * noise
        fade = min(1, t / .12, (8 - t) / .12)
        if name == "river":
            # Water texture modulated by uneven ripples.
            sample = (.055 + .02 * sin(tau * 3.125 * t)) * (fast + .32 * noise)
        elif name in ("park", "museum_plaza"):
            # Leaves and short bird chirps.
            chirp = sin(tau * (1110 * t + 14 * sin(tau * 1.375 * t)))
            sample = .055 * fast + .018 * max(0, sin(tau * .625 * t)) ** 12 * chirp
        elif name == "night_market":
            # Lowpass overlapping voices in a crowd.
            crowd = sum(sin(tau * (f * t + 1.6 * sin(tau * speed * t)))
                        * (.5 + .5 * sin(tau * speed * t)) for f, speed in
                        ((131, .875), (187, 1.125), (232, 1.625)))
            sample = .009 * crowd + .11 * slow + .045 * fast
        else:
            sample = .018 * sin(tau * 58 * t) + .14 * slow + .030 * fast
        track.append(fade * sample)
    return track


def boss_phrase(name, victory):
    if victory:
        notes = (67, 69, 71, 74, 79) if name == "market" else (62, 67, 71, 76, 81)
        times = (0, .19, .40, .62, .86)
    else:
        notes = (55, 55, 61, 60) if name == "market" else (49, 49, 55, 56)
        times = (0, .23, .58, .86) if name == "market" else (0, .36, .71, .97)
    frames = round(1.5 * RATE)
    track = array("f", [0]) * frames
    for at, note in zip(times, notes):
        length = min(.60, 1.5 - at)
        place(track, at, length, bell if victory else guitar, .21, note)
        place(track, at, length, bass, .12, note - 12)
        place(track, at, min(.18, length), gong if name == "museum" else kick, .12, note)
    return track


def save_ogg(name, track):
    pcm = array("h", (round(32767 * sample) for sample in track))
    if sys.byteorder == "big":
        pcm.byteswap()
    output = Path(__file__).with_name(f"{name}.ogg")
    with subprocess.Popen(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "s16le",
         "-ar", str(RATE), "-ac", "1", "-i", "pipe:0", "-c:a", "vorbis", "-strict", "experimental", "-ac", "2",
         "-q:a", "4" if name.startswith("station_") else "2", str(output)], stdin=subprocess.PIPE
    ) as encoder:
        encoder.communicate(pcm.tobytes())
        if encoder.returncode:
            raise RuntimeError(f"FFmpeg failed encoding {name}")


def render_stop(name):
    if name == "station":
        return render()
    if name in BATTLE_SCORES:
        tracks = battle_score(name)
    else:
        tracks = {"score": rest_score(name)}
    tracks["ambience"] = ambience(name)
    if name in ("market", "museum"):
        tracks["intro"] = boss_phrase(name, False)
        tracks["victory"] = boss_phrase(name, True)
    return tracks


if __name__ == "__main__":
    for stop in sys.argv[1:] or ("station", "plaza", "river", "market", "night_market", "park", "museum_plaza", "museum"):
        for part, samples in render_stop(stop).items():
            save_ogg(f"{stop}_{part}", samples)
