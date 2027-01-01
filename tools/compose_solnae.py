"""Render four original, sample-free LittleVillage loops into a staging folder.

Run python3 tools/compose_solnae.py OUTPUT_DIR with numpy and ffmpeg installed.
The score below uses MIDI note numbers only for pitch. Oscillators, filters,
envelopes and synthetic field sounds are calculated here, with no soundfont.
"""
import json
from pathlib import Path
import subprocess
import sys

import numpy as np

RATE = 44100
TAU = np.pi * 2
sin = np.sin
exp = np.exp


def seconds(length):
    return np.arange(round(length * RATE)) / RATE


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def noise(rng, n, low, high):
    # A smooth band of noise for fingers, breath, wind or water.
    freq = np.fft.rfftfreq(n, 1 / RATE)
    shape = np.minimum(freq / low, 1) ** 2 / (1 + (freq / high) ** 4)
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * shape, n)
    return x / x.std()


class Score:
    def __init__(self, length, bars, seed):
        self.rng = np.random.default_rng(seed)
        self.beat = length / bars / 3
        self.track = np.zeros(length * RATE)

    def mix(self, start, x):
        # Circular timeline. The decay of a note at the end survives the loop.
        pos = round(start * RATE) % len(self.track)
        n = min(len(self.track) - pos, len(x))
        self.track[pos:pos+n] += x[:n]
        self.track[:len(x)-n] += x[n:]

    def note(self, at, pitch, gain, voice="silk", beats=1):
        f = hz(pitch)
        length = beats * self.beat
        t = seconds(length + .28 if voice in ("reed", "bow") else 2.3)
        u = self.rng.uniform
        if voice in ("reed", "bow"):
            # A single air column, short scoop, delayed breath vibrato.
            trem = sin(TAU * u(4.45, 5.3) * t)
            depth = 1 - exp(-t * 3)
            bend = .005 * depth * trem - .020 * exp(-t * 24)
            a = TAU * f / RATE * np.cumsum(1 + bend)
            env = (1 - exp(-t * (5 if voice == "bow" else 19))) ** 2
            env *= np.minimum(1, np.maximum(0, (length+.23-t)/.38)) ** 1.7
            env *= .87 + .065*trem + .085*sin(t*4.8)
            x = sin(a) + .17*sin(2*a) + .09*sin(3*a+.9)
            if voice == "reed":
                x += noise(self.rng, len(t), 900, 4300)*(.042+.105*exp(-t*9))
            else:
                x += .27*sin(a*1.0036) + .12*sin(4*a)
            x *= env
        elif voice == "bell":
            x = sum(g * sin(TAU*f*r*t) * exp(-k*t)
                    for r, g, k in [(1,1,2.0),(2.73,.19,4.6),(4.11,.08,8)])
            x *= 1-exp(-t*160)
        elif voice == "wood":
            x = (sin(TAU*f*t + 2*(1-exp(-32*t))) + .23*sin(TAU*f*2.8*t))*exp(-t*17)
            x *= 1-exp(-t*220)
        else:
            # A plucked bridge with individually decaying partials, sympathetic
            # resonance and light left-hand pitch pressure after the attack.
            bend = .013 * exp(-t*34) + .015 * exp(-((t-.32)/.12)**2)
            bend += .004 * sin(TAU*4.5*t)*(1-exp(-t*6))
            a = TAU*f/RATE*np.cumsum(1+bend)
            point = u(.19,.32)
            x = np.zeros_like(t)
            for k in range(1, 9):
                amp = sin(np.pi*k*point)/k**1.28
                x += amp*sin(a*k*(1+.00016*k*k))*exp(-t*(1.84+.56*k**1.36))
            x += .13*sin(a*1.004)*exp(-t*2)
            x += .095*noise(self.rng,len(t),400,3300)*exp(-t*55)
            x *= (1-exp(-t*265))
        x *= np.minimum(1,(t[-1]-t)*15)
        self.mix(at*self.beat+u(-.008,.008), gain*u(.94,1.04)*x)

    def ground(self, bass, inner, level):
        for bar, (lo, mid) in enumerate(zip(bass, inner)):
            at = bar * 3
            self.note(at, lo, level, "bow", 2.45)
            self.note(at+.04, lo+12, level*1.16)
            self.note(at+1.03, mid, level*.91)
            if bar % 4 != 3:
                self.note(at+2.44, mid-5, level*.55)

    def melody(self, voice, notes, gain):
        for at, pitch, duration in notes:
            self.note(at, pitch, gain, voice, duration)

    def air(self, rain=False):
        t = np.arange(len(self.track))/RATE
        wash = .86 + .12*sin(TAU*t/9) + .09*sin(TAU*t/6)
        self.track += noise(self.rng,len(t),180,650)*wash*(.046 if rain else .011)
        if rain:
            self.track += noise(self.rng,len(t),650,5600)*wash*.052
            for _ in range(390):
                p = seconds(.13)
                f = self.rng.uniform(410,2650)
                drop = sin(TAU*f*p*(1+p*2))*exp(-p*65)*(1-exp(-p*690))
                self.mix(self.rng.uniform(0,18),self.rng.uniform(.009,.079)*drop)
        else:
            self.track += noise(self.rng,len(t),1300,3700)*wash*.003

    def room(self):
        dry = self.track.copy()
        for d, a in [(.032,.077),(.084,.054),(.134,.041),(.265,.035),(.396,.026)]:
            self.track += np.roll(dry, round(RATE*d))*a
        # Soft diffuse tail from a deterministic, damped impulse.
        t = seconds(1.55)
        impulse = self.rng.normal(size=len(t))*exp(-t*4)*(1-exp(-t*12))
        impulse *= .16 / np.linalg.norm(impulse)
        self.track += np.fft.irfft(np.fft.rfft(dry)*np.fft.rfft(impulse,len(dry)),len(dry))
        ramp = sin(np.linspace(0,np.pi/2,220))**2
        self.track[:220] *= ramp
        self.track[-220:] *= ramp[::-1]

    def export(self, path):
        self.room()
        cmd = ["ffmpeg","-hide_banner","-f","f32le","-ar",str(RATE),"-ac","1","-i","pipe:0"]
        probe = cmd + ["-af","loudnorm=I=-18:print_format=json","-f","null","-"]
        result = subprocess.run(probe, input=self.track.astype("<f4").tobytes(),
                                stderr=subprocess.PIPE, check=True).stderr.decode()
        meter = json.loads(result[result.rindex("{"):result.rindex("}")+1])
        level = min(-18-float(meter["input_i"]), -1.9-float(meter["input_tp"]))
        data = (self.track*10**(level/20)).astype("<f4").tobytes()
        subprocess.run(cmd+["-loglevel","error","-y","-c:a","libvorbis","-q:a","3",str(path)],
                       input=data, check=True)
        print(path.name, path.stat().st_size, "bytes", flush=True)


def morning():
    s = Score(32,16,500)
    s.ground([38,43,35,33,43,38,40,33,35,43,38,33,43,40,33,38],
             [57,59,54,52,59,57,55,52,54,59,57,52,59,55,52,57], .245)
    # The first question is plucked. The reed echoes from across the yard.
    for at, pitch, strength in [
        (.10,62,.71),(.80,64,.49),(1.46,67,.56),(2,69,.68),(3.20,71,.66),
        (4.54,69,.49),(5.03,67,.45),(6.08,64,.54),(7.77,62,.31),
        (8.1,59,.39),(10.55,57,.45),(11.17,62,.36),(14.11,64,.44),
        (15.06,67,.36),(16.53,64,.43),(17,62,.32),(19.55,59,.39),(20,64,.37),
        (22.0,57,.27),(23.18,62,.47),(24.07,71,.63),(24.87,69,.51),
        (25.5,67,.50),(26.01,64,.46),(27.08,62,.55),(28.53,67,.37),
        (29.18,69,.43),(31.45,62,.43),(32.08,64,.46),(33.21,69,.39),
        (34.73,67,.38),(35.11,62,.32),(37.73,59,.39),(39.20,64,.44),
        (40.55,67,.43),(41.05,64,.42),(42.1,62,.51),(43.44,59,.26),
        (44.18,57,.45),(45.11,62,.59),(46.35,57,.26)]:
        s.note(at,pitch,strength)
    s.melody("reed",[
        (6.72,69,.89),(7.76,71,.35),(8.21,74,1.69),(10.14,71,.61),
        (11.21,69,.59),(12.04,67,1.47),(13.63,69,.42),(14.17,64,1.28),
        (16.6,62,.62),(17.43,64,.28),(18.09,67,.72),(19.02,71,1.39),
        (20.64,69,1.73),(23.05,64,.49),(23.58,67,.37),
        (28.48,71,.94),(29.54,74,1.42),(31.07,76,.51),(31.74,74,.86),
        (32.74,71,.27),(33.17,69,1.64),(35.45,67,.49),(36.08,71,1.74),
        (37.97,69,.62),(38.73,67,.32),(39.15,64,1.24),(41.50,62,.34),
        (42.07,64,1.34),(43.69,62,2.45)], .34)
    for at in [0,6,12,18,24,27,30,36,42]:
        s.note(at+.12,38,.23,"wood")
        s.note(at+2.07,65,.083,"wood")
    for at, pitch in [(3.4,83),(12.13,79),(24.27,86),(36.36,83),(45.68,81)]:
        s.note(at,pitch,.085,"bell")
    return s


def porch(kind):
    s = Score(18,8,511+kind)
    s.air(kind==1)
    if kind==0:
        s.ground([43,38,40,43,35,38,33,43],[62,57,59,62,54,57,52,62],.20)
        s.melody("reed",[(2.4,67,.45),(3.05,69,.78),(4.08,74,1.1),(5.58,71,1.85),
                          (12.2,64,.83),(13.25,67,1.25),(14.86,69,.65),(16,62,1.7),
                          (18.28,64,.36),(18.85,62,.41),(19.69,59,.82),(21,55,1.69)],.264)
        for at,pitch in [(.12,71),(1.43,67),(2,62),(8.22,67),(9.25,71),(10.68,69),
                         (11.17,67),(15.69,69),(18.35,57),(22.44,62)]:
            s.note(at,pitch,.37)
        for at in [2.15,2.47,8.35,12.41,12.78]:
            p=seconds(.19)
            s.mix(at,.02*sin(TAU*(1800*p+740*sin(p*8)*p))*sin(np.pi*p/.19)**3)
    elif kind==1:
        s.ground([40,35,38,33,40,43,35,40],[59,54,57,52,59,62,54,59],.186)
        for at,pitch in [(.52,64),(1.63,67),(2.45,64),(4.13,59),(6.57,62),(8.13,57),
                         (10.24,59),(12.45,64),(13.32,67),(14.07,71),(15.51,69),
                         (17.38,67),(19.05,62),(20.46,59),(21.34,64)]:
            s.note(at,pitch,.35)
        for at,pitch in [(3.36,83),(9.5,76),(17.57,79)]:
            s.note(at,pitch,.066,"bell")
    else:
        s.ground([35,38,40,35,43,38,33,35],[54,57,59,54,59,57,52,54],.20)
        s.melody("reed",[(.56,59,1.56),(2.24,62,.62),(3.08,64,1.98),(5.63,62,.37),
                          (6.15,59,2.1),(10.16,57,1.27),(12.4,55,.69),(13.36,59,1.42),
                          (15.11,62,1.76),(17.43,57,1.53),(19.23,59,2.06)],.24)
        for at,pitch in [(1.71,71),(5.33,69),(8.57,67),(9.08,62),(11.55,59),
                         (14.64,67),(16.07,69),(18.16,64),(21.51,62),(22.06,59)]:
            s.note(at,pitch,.25)
        for at in [1.3,2.15,3.07,8.39,9.26,13.25,16.34]:
            for j in range(4):
                p=seconds(.046)
                s.mix(at+j*.059,.013*sin(TAU*3560*p)*sin(np.pi*p/.046)**2)
    return s


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(exist_ok=True,parents=True)
    morning().export(out/"countryside_morning.ogg")
    for i, name in enumerate(("day","rain","evening")):
        porch(i).export(out/("porch_"+name+".ogg"))
