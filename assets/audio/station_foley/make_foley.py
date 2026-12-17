"""Rebuild the station one-shots with Python 3, using only the standard library."""
import math
from math import exp, sin, cos, tau
from pathlib import Path
import random
import struct
import wave

RATE = 24000
ROOT = Path(__file__).resolve().parent


class Take:
    def __init__(self, seconds, seed):
        self.signal = [0.] * round(seconds * RATE)
        self.rng = random.Random(seed)

    def hit(self, start, gain, freq, decay, width=0, attack=.00035, fall=0):
        # Width excites a damped resonator with fresh noise. Zero gives a free mode.
        pos = round(start * RATE)
        a = exp(-math.pi * width / RATE)
        coeff = 2 * a * cos(tau * freq / RATE)
        scale = math.sqrt(6 * (1 - a*a)) * sin(tau * freq / RATE)
        prev = older = 0.
        for i in range(min(len(self.signal)-pos, round(8 * decay * RATE))):
            t = i / RATE
            if width:
                older, prev = prev, coeff*prev - a*a*older + scale*self.rng.uniform(-1, 1)
                sample = prev
            else:
                sample = sin(tau * (freq*t + fall*.009*(1-exp(-t/.009))))
            self.signal[pos+i] += gain * sample * exp(-t/decay) * min(1, t/attack)

    def save(self, name, peak=.79):
        length = len(self.signal)
        # Suppress sub-bass rumble and DC left by the noise resonators.
        low = 0.
        for i,x in enumerate(self.signal):
            low += .011 * (x - low)
            self.signal[i] -= low
        level = max(map(abs, self.signal))
        pcm = [round(32767*peak*math.tanh(1.7*x/level)/math.tanh(1.7)
                     * min(1, (length-i-1)/360)) for i,x in enumerate(self.signal)]
        path = ROOT / (name+'.wav')
        with wave.open(str(path), 'wb') as out:
            out.setparams((1,2,RATE,0,'NONE',''))
            out.writeframes(struct.pack('<%dh' % length,*pcm))
        with wave.open(str(path),'rb') as check:
            assert check.getparams()[:4] == (1,2,RATE,length)
            data = struct.unpack('<%dh' % length,check.readframes(length))
            assert data[0] == data[-1] == 0 and 0 < max(map(abs,data)) < 32767
            print(name,length/RATE, 'peak %.2f RMS %.2f' % (
                20*math.log10(max(map(abs,data))/32768),
                10*math.log10(sum(x*x for x in data)/length/32768**2)))


def step(surface, side):
    s = Take(dict(asphalt=.17,tile=.155,tunnel=.24)[surface], 730*len(surface)+side)
    u = s.rng.uniform
    for time, strength in [(0,1), (u(.032,.053),u(.51,.68))]:
        s.hit(time, .8*strength, u(100,121), .019, attack=.002, fall=98)
        s.hit(time, .29*strength, 310, .018, 220)
        s.hit(time, .14*strength, 930, .013, 850)
        s.hit(time, .23*strength, 2900, .005, 2200)
    if surface == 'asphalt':
        s.hit(.011,.14,1700,.048,1650,.016)
        for _ in range(58):
            s.hit(u(.002,.107),u(.03,.21),u(1780,5800),u(.0004,.002),920,.00009)
    elif surface == 'tile':
        for freq, amp in [(765,.39),(1710,.28),(3446,.17),(4672,.11)]:
            s.hit(.001,amp,freq,.009)
        s.hit(.015,.15,2100,.011,1040)
        s.hit(.035,.12,3700,.017,930)
    else:
        # Early wall returns followed by diffuse scattering in the underpass.
        s.hit(.002,.33,515,.025,180)
        direct = s.signal[:]
        for delay, amp in [(.023,.39),(.039,-.27),(.065,.23),(.091,.14)] + [
                (d,u(-.125,.125)*exp(-d/.115))
                for d in (u(.026,.21) for _ in range(135))]:
            offset = round(delay*RATE)
            for i in range(offset,len(direct)):
                s.signal[i] += amp * direct[i-offset]
    s.save(f'{surface}_{side}')


def crate():
    s = Take(.52,217)
    u = s.rng.uniform
    # Split, then boards striking the pavement at unequal intervals.
    for t, mass, pitch in [(0,1,1),(.042,.62,1.4),(.143,.68,.87),(.206,.47,1.34),
                           (.279,.31,1.03),(.37,.18,1.26)]:
        s.hit(t,1.25*mass,85*pitch,.041,attack=.001,fall=88)
        for f, g in [(208,.72),(452,.46),(912,.24),(1531,.21)]:
            s.hit(t,mass*g,f*pitch,.025,43)
        s.hit(t,.37*mass,2010,.015,1750)
    for _ in range(33):
        s.hit(u(0,.115),u(.14,.65),u(930,4300),u(.001,.006),650,.0001)
    s.save('crate',.88)


def parcel():
    s = Take(.365,23)
    u = s.rng.uniform
    for t,g in [(0,1),(.037,.65),(.081,.81),(.167,.62),(.228,.31)]:
        s.hit(t,g,231,.024,165)
        s.hit(t,.36*g,740,.034,459)
        s.hit(t,.22*g,2970,.023,2070,.005)
        # Groups of short fibre snaps along each crease.
        for _ in range(31):
            s.hit(t+u(0,.046),g*u(.14,.57),u(1490,7310),u(.0005,.0031),1600,.0001)
    s.save('parcel',.85)


def cart():
    s = Take(.68,131)
    u = s.rng.uniform
    # Tubular frame flexes on impact, then the two casters bounce independently.
    for f,g in [(294,.39),(477,.48),(494,.21),(1221,.19),(1829,.13),(3503,.09)]:
        s.hit(0,g,f,.115,fall=f*.083)
        s.hit(.104,g*.6,f,.094,fall=-f*.025)
    for t,g in [(0,1),(.079,.64),(.113,.74),(.19,.48),(.237,.4),(.277,.37),
                (.322,.32),(.365,.28),(.427,.23),(.463,.17),(.501,.11)]:
        s.hit(t,.78*g,119,.032,99)
        s.hit(t,.42*g,2300,.009,1940)
        for _ in range(4):
            s.hit(t+u(0,.021),g*u(.09,.32),u(1800,4450),.018,97)
    s.save('cart',.85)


if __name__ == '__main__':
    for surface in ['asphalt','tile','tunnel']:
        for side in (1,2):
            step(surface,side)
    crate()
    parcel()
    cart()
