"""Lotus Blade — "Petals Over the Old Sanctuary"
Original track, synthesized from scratch (no samples). Seamless loop.

Scale: D Hirajoshi-flavoured minor pentatonic (D E F A Bb), 72 BPM, 4/4, 32 bars.
Voices: koto (Karplus-Strong pluck), shakuhachi-style flute, warm pad, bass pluck,
        soft taiko, wind chime sparkles. Simple stereo reverb.
"""
import numpy as np
import sys

SR = 44100
BPM = 72
BEAT = 60 / BPM
BAR = 4 * BEAT
BARS = 32
LEN = int(BARS * BAR * SR)
rng = np.random.default_rng(7)

def midi(n): return 440.0 * 2 ** ((n - 69) / 12)
NOTE = {'C': 0, 'C#': 1, 'D': 2, 'Eb': 3, 'E': 4, 'F': 5, 'F#': 6, 'G': 7, 'Ab': 8, 'A': 9, 'Bb': 10, 'B': 11}
def n(name):  # 'D4' -> midi
    pitch, octv = name[:-1], int(name[-1])
    return 12 * (octv + 1) + NOTE[pitch]

L = np.zeros(LEN + SR * 6)
R = np.zeros(LEN + SR * 6)

def place(sig, t, pan=0.0, gain=1.0):
    i = int(t * SR)
    if i < 0:   # starts before the loop point: wrap the early part to the end
        pre = sig[:-i]
        place(pre, (LEN + i) / SR, pan, gain)
        sig = sig[-i:]; i = 0
    end = min(i + len(sig), len(L))
    sig = sig[:end - i] * gain
    l = np.cos((pan + 1) * np.pi / 4); r = np.sin((pan + 1) * np.pi / 4)
    L[i:end] += sig * l * 1.414
    R[i:end] += sig * r * 1.414

# ---------------------------------------------------------------- instruments
def koto(freq, dur=2.5, bright=0.5):
    """Karplus-Strong plucked string with a soft attack."""
    N = int(SR / freq)
    buf = rng.uniform(-1, 1, N) * np.hanning(N) ** 0.3
    out = np.zeros(int(dur * SR))
    decay = 0.996 + 0.003 * (1 - bright)
    idx = 0
    for i in range(len(out)):
        v = buf[idx]
        nxt = buf[(idx + 1) % N]
        buf[idx] = decay * (bright * v + (1 - bright) * 0.5 * (v + nxt))
        out[i] = v
        idx = (idx + 1) % N
    # gentle pitch-bend "oshide" at the start like a real koto
    env = np.minimum(1, np.arange(len(out)) / (0.004 * SR))
    return out * env * 0.55

def koto_fast(freq, dur=2.5, bright=0.5):
    """Vectorised-ish Karplus-Strong (block processing) for speed.
    The string length is an integer, so render slightly sharp and resample to the exact pitch."""
    N = int(np.floor(SR / freq - 0.5))
    f0 = SR / (N - 0.5 * (1 - bright))  # loop delay: N minus the averaging filter delay
    ratio = f0 / freq                # >= 1: stretch to land exactly on freq
    total = int(dur * SR / ratio) + 2
    out = np.empty(total)
    buf = rng.uniform(-1, 1, N)
    decay = 0.9965 + 0.003 * (1 - bright)
    pos = 0
    while pos < total:
        take = min(N, total - pos)
        out[pos:pos + take] = buf[:take]
        rolled = np.roll(buf, -1)
        buf = decay * (bright * buf + (1 - bright) * 0.5 * (buf + rolled))
        pos += take
    # resample so the note is perfectly in tune
    want = int(dur * SR)
    src_pos = np.arange(want) / ratio
    out = np.interp(src_pos, np.arange(total), out)
    env = np.minimum(1, np.arange(want) / (0.003 * SR))
    tail = np.ones(want); fade = int(0.3 * SR)
    tail[-fade:] = np.linspace(1, 0, fade)
    return out * env * tail * 0.5

def flute(freq, dur):
    """Breathy flute: sine + 2nd/3rd partials, delayed vibrato, breath noise, soft attack."""
    t = np.arange(int(dur * SR)) / SR
    vib_depth = np.clip((t - 0.35) / 0.6, 0, 1) * 0.006
    ph = 2 * np.pi * freq * (t + vib_depth / (2 * np.pi * 5.2) * np.sin(2 * np.pi * 5.2 * t) * freq / freq)
    phase = 2 * np.pi * np.cumsum(freq * (1 + vib_depth * np.sin(2 * np.pi * 5.2 * t))) / SR
    tone = np.sin(phase) + 0.18 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    noise = rng.normal(0, 1, len(t))
    # band-limit the breath around the note
    from scipy.signal import butter, lfilter
    b, a = butter(2, [min(freq * 0.8, SR / 2 - 100) / (SR / 2), min(freq * 4, SR / 2 - 100) / (SR / 2)], 'band')
    breath = lfilter(b, a, noise)
    breath /= (np.std(breath) + 1e-9)
    att = np.minimum(1, t / 0.12)
    rel = np.minimum(1, (dur - t) / 0.25)
    swell = 0.85 + 0.15 * np.sin(np.pi * np.clip(t / dur, 0, 1))
    # a short airy "chiff" at the start, then only a faint breath under the tone
    chiff = np.exp(-t / 0.07)
    air = breath * (0.035 + 0.22 * chiff)
    return (tone * 0.5 + air) * att * np.clip(rel, 0, 1) * swell * 0.32

def pad(freqs, dur):
    """Warm pad: detuned triangle-ish voices, slow swell, low-passed."""
    t = np.arange(int(dur * SR)) / SR
    sig = np.zeros(len(t))
    for f in freqs:
        for det in (-0.004, 0.0, 0.0045):
            ph = 2 * np.pi * f * (1 + det) * t + rng.uniform(0, 6.28)
            sig += (np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph))
    from scipy.signal import butter, lfilter
    b, a = butter(2, 1400 / (SR / 2), 'low')
    sig = lfilter(b, a, sig)
    env = np.minimum(1, t / 1.6) * np.clip((dur - t) / 1.6, 0, 1)
    return sig / (len(freqs) * 3) * env * 0.42

def bass(freq, dur):
    t = np.arange(int(dur * SR)) / SR
    s = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(4 * np.pi * freq * t)
    env = np.minimum(1, t / 0.01) * np.exp(-t * 1.4)
    return s * env * 0.42

def taiko(dur=1.2, pitch=70):
    t = np.arange(int(dur * SR)) / SR
    f = pitch * (1 + 1.2 * np.exp(-t * 30))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 5.5)
    hit = rng.normal(0, 1, len(t)) * np.exp(-t * 60) * 0.3
    return (s + hit) * 0.55

def chime(freq, dur=3.0):
    t = np.arange(int(dur * SR)) / SR
    s = (np.sin(2 * np.pi * freq * t) + 0.4 * np.sin(2 * np.pi * freq * 2.76 * t) * np.exp(-t * 3))
    return s * np.exp(-t * 1.6) * np.minimum(1, t / 0.002) * 0.12

# ---------------------------------------------------------------- composition
# 2-bar chords (root, chord tones for pad, arpeggio notes)
CHORDS = [
    ('D2', ['D3', 'A3', 'F4'],  ['D4', 'A4', 'D5', 'E5', 'F5', 'E5', 'D5', 'A4']),
    ('Bb1', ['Bb2', 'F3', 'D4', 'A4'], ['Bb3', 'F4', 'A4', 'D5', 'F5', 'D5', 'A4', 'F4']),
    ('F2', ['F3', 'A3', 'D4'],  ['F4', 'A4', 'D5', 'E5', 'A5', 'E5', 'D5', 'A4']),
    ('A1', ['A2', 'E3', 'A3', 'D4'], ['A3', 'E4', 'A4', 'Bb4', 'E5', 'Bb4', 'A4', 'E4']),
]

def chord_at(bar):
    return CHORDS[(bar // 2) % 4]

# flute melody (bar, beat, note, beats)
FLUTE_B = [
    (8, 0, 'A4', 2), (8, 2, 'D5', 1.5), (8, 3.5, 'E5', 0.5),
    (9, 0, 'F5', 3), (9, 3, 'E5', 1),
    (10, 0, 'D5', 2), (10, 2, 'A4', 2),
    (11, 0, 'Bb4', 3), (11, 3, 'A4', 1),
    (12, 0, 'F4', 1.5), (12, 1.5, 'A4', 0.5), (12, 2, 'D5', 2),
    (13, 0, 'E5', 2), (13, 2, 'F5', 1), (13, 3, 'E5', 1),
    (14, 0, 'D5', 4),
    (15, 0, 'E5', 1), (15, 1, 'D5', 1), (15, 2, 'A4', 2),
]
FLUTE_C = [  # higher, more open answer phrase
    (16, 0, 'D5', 1), (16, 1, 'F5', 1), (16, 2, 'A5', 2),
    (17, 0, 'Bb5', 2), (17, 2, 'A5', 1), (17, 3, 'F5', 1),
    (18, 0, 'E5', 3), (18, 3, 'D5', 1),
    (19, 0, 'E5', 4),
    (20, 0, 'F5', 1.5), (20, 1.5, 'E5', 0.5), (20, 2, 'D5', 2),
    (21, 0, 'A4', 2), (21, 2, 'Bb4', 2),
    (22, 0, 'A4', 3), (22, 3, 'E5', 1),
    (23, 0, 'D5', 4),
]
FLUTE_D = [  # returns, softer
    (24, 0, 'A4', 2), (24, 2, 'D5', 2),
    (25, 0, 'F5', 2), (25, 2, 'E5', 2),
    (26, 0, 'D5', 3), (26, 3, 'E5', 1),
    (27, 0, 'A4', 4),
]
KOTO_MELODY = [  # koto lead in section C (bars 16-23), plucked octave above
    (16, 0.5, 'A5'), (16, 1.5, 'F5'), (17, 0.5, 'D6'), (17, 2.5, 'A5'),
    (18, 0.5, 'E5'), (18, 1.5, 'F5'), (19, 1, 'A5'), (19, 3, 'E5'),
    (20, 0.5, 'D5'), (20, 2.5, 'F5'), (21, 0.5, 'A5'), (21, 1.5, 'Bb5'),
    (22, 0.5, 'A5'), (22, 2.5, 'E5'), (23, 1, 'D5'), (23, 2, 'A4'),
]

def T(bar, beat=0.0): return (bar * 4 + beat) * BEAT

def build():
    print('pads, bass, arps...', file=sys.stderr)
    for bar in range(0, BARS, 2):
        root, pad_notes, arp = chord_at(bar)
        place(pad([midi(n(x)) for x in pad_notes], 2 * BAR + 1.2), T(bar) - 0.3, 0.0, 1.0)
        # bass from bar 4
        if 4 <= bar < 30:
            place(bass(midi(n(root)), 2.2), T(bar), -0.1, 1.0)
            place(bass(midi(n(root)) * 1.5, 1.2), T(bar + 1, 0), -0.1, 0.45)
        # koto arpeggio: sparse in intro, full in A/B/D, lighter in C
        density = 0
        if bar < 4: density = 1
        elif bar < 16: density = 2
        elif bar < 24: density = 1
        elif bar < 28: density = 2
        else: density = 1
        for half in range(2):
            for i, note in enumerate(arp):
                beat = i * 0.5
                if density == 1 and i % 2 == 1:
                    continue
                f = midi(n(note))
                vel = 0.75 if i % 4 == 0 else 0.5
                pan = -0.35 + 0.7 * (i / 7)
                place(koto_fast(f, 2.2, 0.55), T(bar + half, beat) + rng.normal(0, 0.006), pan, vel)

    print('flute...', file=sys.stderr)
    for bar, beat, note, beats in FLUTE_B + FLUTE_C + FLUTE_D:
        place(flute(midi(n(note)), beats * BEAT + 0.15), T(bar, beat), 0.15, 1.0)

    print('koto lead...', file=sys.stderr)
    for bar, beat, note in KOTO_MELODY:
        place(koto_fast(midi(n(note)), 2.6, 0.7), T(bar, beat), -0.2, 0.9)

    print('taiko & chimes...', file=sys.stderr)
    for bar in range(16, 24):
        place(taiko(1.4, 62), T(bar, 0), 0.0, 0.8)
        if bar % 2 == 1:
            place(taiko(1.0, 80), T(bar, 2.5), 0.1, 0.45)
    for bar in (7, 15, 23):
        place(taiko(1.6, 58), T(bar, 3), 0.0, 0.6)
    for bar in range(0, BARS, 4):
        for k in range(3):
            note = rng.choice(['D6', 'E6', 'A6', 'F6', 'Bb6'])
            place(chime(midi(n(note))), T(bar, 1 + k * 1.3 + rng.uniform(0, 0.3)), rng.uniform(-0.7, 0.7), 0.8)

def reverb(x, seconds=2.8, mix=0.28):
    from scipy.signal import fftconvolve
    t = np.arange(int(seconds * SR)) / SR
    ir_l = rng.normal(0, 1, len(t)) * np.exp(-t * 3.2)
    ir_r = rng.normal(0, 1, len(t)) * np.exp(-t * 3.2)
    ir_l[:int(0.02 * SR)] = 0; ir_r[:int(0.023 * SR)] = 0
    ir_l /= np.sqrt(np.sum(ir_l ** 2)); ir_r /= np.sqrt(np.sum(ir_r ** 2))
    return fftconvolve(x[0], ir_l)[:len(x[0])], fftconvolve(x[1], ir_r)[:len(x[1])], mix

if __name__ == '__main__':
    build()
    print('reverb...', file=sys.stderr)
    wl, wr, mix = reverb((L, R))
    outL = L * (1 - mix) + wl * mix * 1.6
    outR = R * (1 - mix) + wr * mix * 1.6
    # seamless loop: fold everything past the loop point back onto the start
    tailL, tailR = outL[LEN:], outR[LEN:]
    outL = outL[:LEN].copy(); outR = outR[:LEN].copy()
    k = min(len(tailL), LEN)
    outL[:k] += tailL[:k]; outR[:k] += tailR[:k]
    # gentle master: soft clip + normalise
    st = np.stack([outL, outR], axis=1)
    st = np.tanh(st * 1.2) / np.tanh(1.2)
    st *= 0.82 / np.max(np.abs(st))
    # remove any step at the loop point so it loops without a click
    n_ramp = int(0.02 * SR)
    jump = st[0] - st[-1]
    st[-n_ramp:] += np.outer(np.linspace(0, 1, n_ramp) ** 2, jump)
    pcm = (st * 32767).astype(np.int16)
    from scipy.io import wavfile
    wavfile.write(sys.argv[1] if len(sys.argv) > 1 else 'out.wav', SR, pcm)
    print('done', LEN / SR, 'seconds', file=sys.stderr)
