"""各位旅客，歡迎來到台中車站。 Run from the folder containing Kokoro weights."""
import argparse
import json
from pathlib import Path
import wave
import numpy as np
import onnxruntime as ort

rate = 24000
parser = argparse.ArgumentParser()
parser.add_argument("--train", action="store_true", help="各位旅客，請先下車，再上車。")
train = parser.parse_args().train
if train:
    phones = "ㄍㄜ4为4/ㄌㄩ3ㄎㄜ4, ㄑ应3/ㄒ言1/ㄒ压4ㄔㄜ1, ㄗㄞ4/ㄕㄤ4ㄔㄜ1."
else:
    phones = "ㄍㄜ4为4/ㄌㄩ3ㄎㄜ4, ㄏ万1应2/ㄌㄞ2ㄉㄠ4/ㄊㄞ2ㄓ中1/ㄔㄜ1ㄓㄢ4."
vocab = json.loads(Path("tokenizer.json").read_text())["model"]["vocab"]
style = np.fromfile("zf_001.bin", "<f4").reshape(-1, 256)[[len(phones)]]
session = ort.InferenceSession("model_int8.onnx", providers=["CPUExecutionProvider"])
voice = session.run(None, {
    "input_ids": np.array([[0, *map(vocab.__getitem__, phones), 0]], np.int64),
    "style": style, "speed": np.array([0.89 if train else 0.96], np.float32),
})[0].flatten().astype(float)
active = np.flatnonzero(abs(voice) > .008 * abs(voice).max())
voice = voice[max(0, active[0]-960):active[-1]+1920]
print('speech',len(voice)/rate)

def rms(x):
    return np.sqrt(np.mean(x*x))

# Gentle syllable levelling, retaining the quiet gaps.
level = np.sqrt(np.maximum(0, np.convolve(voice**2, np.ones(1440)/1440, 'same')))
voice /= np.sqrt(level + .45*rms(voice))
dry = np.pad(voice / rms(voice), (18000, 7200))
for start, hz, decay in [(0.018, 587.33, .135), (.192, 880, .153), (.39, 739.99, .178)]:
    t = np.maximum(0, np.arange(len(dry))/rate-start)
    phase = 2*np.pi*hz*t
    dry += 2.05*(1-np.exp(-t/.005))*np.exp(-t/decay)*(
        np.sin(phase)+.23*np.sin(2.005*phase)*np.exp(-t/.1)+.1*np.sin(3.13*phase)*np.exp(-t/.04))

# PA bandwidth, with four quieter reflections off the station facade.
freq = np.fft.rfftfreq(len(dry), 1/rate)
treble = [1.14, 1.02, .46] if train else [1.12, .9, .28]
response = np.interp(freq,[0,110,260,1200,2400,4200,6200,8200],[0,0,.83,.98,*treble,0])
direct = np.fft.irfft(np.fft.rfft(dry)*response, n=len(dry))
mix = direct.copy()
early = [(559, .102), (1003, -.075)] if train else [(559, .14), (1003, -.11)]
for delay, gain in early + [(1831,.083),(2927,.049)]:
    mix[delay:] += direct[:-delay]*gain

mix[:480] *= np.linspace(0,1,480)
mix[-960:] *= np.linspace(1,0,960)
# Target crest factor with soft saturation.
if rms(mix)/abs(mix).max() > 10**(-14.5/20):
    # Give rounded voices more crest before peak matching.
    mix *= 1 + .22*(mix/abs(mix).max())**2
lo, hi = 0, 2
for _ in range(28):
    drive = (lo+hi)/2
    audio = np.tanh(mix*drive)
    audio *= 10**(-1.5/20)/abs(audio).max()
    if rms(audio) < 10**(-16/20):
        lo = drive
    else:
        hi = drive
print('duration, peak, RMS',len(audio)/rate,20*np.log10(abs(audio).max()),20*np.log10(rms(audio)))
assert 3*rate <= len(audio) <= 5*rate
filename = 'pa_train.wav' if train else 'pa.wav'
with open(filename, 'xb') as stream, wave.open(stream, 'wb') as out:
    out.setparams((1,2,rate,0,'NONE','NONE'))
    out.writeframes(np.rint(audio*32767).astype('<i2').tobytes())
