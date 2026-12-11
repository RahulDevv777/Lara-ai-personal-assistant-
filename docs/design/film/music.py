# Lara film soundtrack: 96 BPM, A minor, 20 s. Pad, sub bass, soft drums, pluck arpeggio and quiet effects,
# all on one beat grid counted from frame 0.
import numpy as np, wave
SR, BPM, DUR = 44100, 96, 20.0
BEAT = 60 / BPM
N = int(SR * DUR)
t = np.arange(N) / SR
mix = np.zeros((N, 2))
rng = np.random.default_rng(7)

def note(m): return 440 * 2 ** ((m - 69) / 12)
def env(n, a, r):
    e = np.ones(n); A = max(1, int(a * SR)); R = max(1, int(r * SR))
    e[:A] = np.linspace(0, 1, A); e[-R:] *= np.linspace(1, 0, R); return e
def lowpass(x, cut):
    a = np.exp(-2 * np.pi * cut / SR); y = np.zeros_like(x); s = 0.0
    for i in range(len(x)): s = (1 - a) * x[i] + a * s; y[i] = s
    return y
def put(sig, start, pan=0.0, gain=1.0):
    i = int(start * SR); j = min(N, i + len(sig))
    if j <= i: return
    l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
    mix[i:j, 0] += sig[:j - i] * l * gain; mix[i:j, 1] += sig[:j - i] * r * gain

# Chords, one per bar (4 beats): Am F C G Am F C Am
chords = [[57, 60, 64], [53, 57, 60], [48, 55, 64], [55, 59, 62], [57, 60, 64], [53, 57, 60], [48, 55, 64], [57, 60, 64]]
bar = 4 * BEAT
for b, ch in enumerate(chords):
    n = int(bar * SR) + int(.6 * SR); tt = np.arange(n) / SR
    sig = np.zeros(n)
    for m in ch:
        for d in (-0.08, 0.08):
            f = note(m) * 2 ** (d / 12)
            sig += 2 * (tt * f % 1) - 1          # soft saw, detuned
    sig = lowpass(sig / 6, 900 if b < 7 else 700) * env(n, .5, .7)
    put(sig, b * bar, pan=0, gain=.16)
    # sub bass from beat 6 to beat 26, on beats 1 and 3
    for k in (0, 2):
        at = b * bar + k * BEAT
        if 6 * BEAT - .01 <= at < 26 * BEAT:
            n2 = int(BEAT * 1.6 * SR); t2 = np.arange(n2) / SR
            put(np.sin(2 * np.pi * note(ch[0] - 24) * t2) * env(n2, .01, .5), at, gain=.30)

# Drums from beat 6 to beat 26: soft kick on every beat, closed hat on the off-beats
for k in range(6, 26):
    at = k * BEAT
    n = int(.35 * SR); t2 = np.arange(n) / SR
    f = 110 * np.exp(-t2 * 30) + 45
    kick = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t2 * 9)
    put(kick, at, gain=.42 if k % 2 == 0 else .3)
    n = int(.06 * SR)
    hat = rng.standard_normal(n); hat = hat - lowpass(hat, 6000); hat *= np.exp(-np.arange(n) / SR * 60)
    put(hat, at + BEAT / 2, pan=.3, gain=.06)

# Pluck arpeggio in eighths while she draws and works (beat 10 to beat 26)
for k in range(20, 52):
    at = k * BEAT / 2
    b = int(at // bar); ch = chords[min(b, 7)]
    m = ch[[0, 1, 2, 1][k % 4]] + 12
    n = int(.5 * SR); t2 = np.arange(n) / SR
    pl = (np.sin(2 * np.pi * note(m) * t2) + .3 * np.sin(4 * np.pi * note(m) * t2)) * np.exp(-t2 * 7)
    put(pl, at, pan=-.25 if k % 2 else .25, gain=.07)

# Effects, in key and soft: a bell when she wakes (beat 2), swells into each cut, a last chime on the outro.
def bell(m, at, gain):
    n = int(1.8 * SR); t2 = np.arange(n) / SR
    s = sum(a * np.sin(2 * np.pi * note(m) * h * t2) for h, a in ((1, 1), (2.01, .4), (3.02, .15))) * np.exp(-t2 * 3)
    put(s, at, gain=gain)
bell(81, 2 * BEAT, .12); bell(88, 2 * BEAT + .02, .06)
for cut in (6, 10, 20, 26):
    n = int(.6 * SR); w = lowpass(rng.standard_normal(n), 2500) * np.linspace(0, 1, n) ** 2
    put(w, cut * BEAT - .6, gain=.10)
bell(76, 26 * BEAT, .10); bell(81, 26 * BEAT + .01, .07)

# Master: gentle fade out, peak at -1 dBFS
fade = int(1.4 * SR); mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
mix /= np.max(np.abs(mix)) / 10 ** (-1 / 20)
data = (mix * 32767).astype(np.int16)
with wave.open('music.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
print('music ok', len(data) / SR)
