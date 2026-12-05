#!/usr/bin/env python3
"""Makes every sound of the game (assets/audio) from code: effects as WAV, music loops as OGG.

Run: python3 tools/make_audio.py   (needs numpy, scipy, soundfile)

Everything is synthesised so the game ships no third-party audio. Music loops are rendered with
their reverb tail folded back onto the start, so they loop without a click.
"""
import os
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(7)


# ---------------------------------------------------------------- building blocks

def t_of(d):
    return np.arange(int(d * SR)) / SR


def env(n, a=0.005, d=0.1, s=0.0, r=0.1, hold=0.0):
    """ADSR envelope over n samples (times in seconds)."""
    out = np.zeros(n)
    ia, idd, ih = int(a * SR), int(d * SR), int(hold * SR)
    i = 0
    seg = min(ia, n - i)
    out[i:i + seg] = np.linspace(0, 1, ia)[:seg]
    i += seg
    seg = min(idd, n - i)
    out[i:i + seg] = (s + (1 - s) * np.exp(-5 * np.linspace(0, 1, idd)))[:seg]
    i += seg
    seg = min(ih, n - i)
    out[i:i + seg] = s
    i += seg
    if i < n:
        rem = n - i
        out[i:] = s * np.exp(-np.linspace(0, 1, rem) * (5 * rem / max(1, int(r * SR))))
    return out


def expdec(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def sine(f, d, phase=0.0):
    t = t_of(d)
    if np.ndim(f):
        ph = 2 * np.pi * np.cumsum(f) / SR
        return np.sin(ph + phase)
    return np.sin(2 * np.pi * f * t + phase)


def tri(f, d):
    t = t_of(d)
    return 2 * np.abs(2 * ((f * t) % 1) - 1) - 1


def saw_bl(f, d, harm=12):
    t = t_of(d)
    out = np.zeros_like(t)
    for k in range(1, harm + 1):
        if f * k > SR / 2.2:
            break
        out += np.sin(2 * np.pi * f * k * t) / k
    return out * 0.6


def noise(d):
    return rng.standard_normal(int(d * SR))


def lp(x, fc, order=2):
    b, a = signal.butter(order, min(fc / (SR / 2), 0.99), "low")
    return signal.lfilter(b, a, x)


def hp(x, fc, order=2):
    b, a = signal.butter(order, min(fc / (SR / 2), 0.99), "high")
    return signal.lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


def fm_bell(f, d, ratio=3.5, index=2.0, tau=0.5):
    t = t_of(d)
    ie = index * expdec(len(t), tau * 0.5)
    return np.sin(2 * np.pi * f * t + ie * np.sin(2 * np.pi * f * ratio * t)) * expdec(len(t), tau)


def pluck(f, d, bright=0.5):
    """Karplus-Strong string: soft, warm plucks for arpeggios."""
    n = int(d * SR)
    p = max(2, int(SR / f))
    buf = lp(rng.uniform(-1, 1, p), 2000 + 9000 * bright, 1)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = 0.5 * (buf[i % p] + buf[(i + 1) % p]) * 0.996
    return out


def reverb_ir(d=1.6, damp=3500, pre=0.012):
    n = int(d * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / (SR * d / 6.0))
    ir = lp(ir, damp)
    ir[: int(pre * SR)] = 0
    return ir / np.sqrt(np.sum(ir ** 2))


def stereo_reverb(x, wet=0.25, d=1.6, damp=3500):
    l = signal.fftconvolve(x, reverb_ir(d, damp))[: len(x) + int(d * SR)]
    r = signal.fftconvolve(x, reverb_ir(d, damp))[: len(x) + int(d * SR)]
    dry = np.concatenate([x, np.zeros(len(l) - len(x))])
    return np.stack([dry + wet * l, dry + wet * r], axis=1)


def norm(x, peak=0.9):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def fade_out(x, d=0.01):
    n = min(len(x), int(d * SR))
    x[-n:] *= np.linspace(1, 0, n)[:, None] if x.ndim == 2 else np.linspace(1, 0, n)
    return x


def save_sfx(name, x, wet=0.12, peak=0.85):
    x = np.asarray(x, float)
    x = hp(x, 30)
    st = stereo_reverb(x, wet, 0.6, 5000)
    st = st[: len(x) + int(0.25 * SR)]
    st = fade_out(norm(st, peak), 0.03)
    sf.write(os.path.join(OUT, name + ".wav"), st.astype(np.float32), SR, subtype="PCM_16")


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def at(x, delay, total=None):
    pad = np.zeros(int(delay * SR))
    y = np.concatenate([pad, x])
    if total:
        y = np.concatenate([y, np.zeros(max(0, int(total * SR) - len(y)))])
    return y


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


# ---------------------------------------------------------------- effects

def make_sfx():
    # UI tap: a tiny wooden "tock".
    d = 0.09
    x = sine(midi(84) * (1 + 0.6 * expdec(int(d * SR), 0.004)), d) * expdec(int(d * SR), 0.018)
    x += 0.3 * bp(noise(d), 1500, 5000) * expdec(int(d * SR), 0.004)
    save_sfx("tap", x, 0.05)

    # Select: two soft bell notes going up.
    x = mix(fm_bell(midi(79), 0.5, 2.0, 1.2, 0.18) * 0.7, at(fm_bell(midi(86), 0.6, 2.0, 1.2, 0.22), 0.07))
    save_sfx("select", x, 0.15)

    # Success: bright arpeggio (major 6/9) with a sparkle.
    notes = [72, 76, 79, 84, 88]
    parts = [at(fm_bell(midi(n), 0.9, 3.0, 1.6, 0.3) * (0.9 - i * 0.08), i * 0.055) for i, n in enumerate(notes)]
    sp = hp(noise(0.6), 6000) * expdec(int(0.6 * SR), 0.12) * 0.12
    save_sfx("success", mix(*parts, at(sp, 0.2)), 0.22)

    # Star: shimmering high bell.
    x = mix(fm_bell(midi(91), 1.0, 3.01, 2.5, 0.35), at(fm_bell(midi(96), 1.0, 3.01, 2.0, 0.3) * 0.6, 0.06))
    save_sfx("star", x, 0.3)

    # Coin: classic two-tone metallic ping.
    d = 0.5
    a = sine(midi(88), 0.07) * env(int(0.07 * SR), 0.001, 0.06, 0.6, 0.01)
    b = fm_bell(midi(93), d, 2.76, 1.0, 0.18)
    save_sfx("coin", mix(a * 0.6, at(b, 0.065)), 0.12)

    # Fanfare: brassy chord stabs C - F - G - C.
    def brass(n, d, vol=1.0):
        f = midi(n)
        e = env(int(d * SR), 0.03, 0.15, 0.7, 0.2, hold=d - 0.3)
        vib = f * (1 + 0.004 * np.sin(2 * np.pi * 5.5 * t_of(d)))
        x = np.zeros(int(d * SR))
        for k in range(1, 10):
            x += np.sin(2 * np.pi * np.cumsum(vib * k) / SR) / k ** 1.2
        return lp(x * e, 3500) * vol
    seq = [(0.0, [60, 64, 67, 72], 0.16), (0.18, [60, 64, 67, 72], 0.16), (0.36, [65, 69, 72, 77], 0.22),
           (0.62, [67, 71, 74, 79], 0.22), (0.9, [72, 76, 79, 84], 1.1)]
    parts = []
    for t0, ch, d in seq:
        for n in ch:
            parts.append(at(brass(n, d, 0.25), t0))
    timp = sine(midi(36) * (1 + 0.3 * expdec(int(0.8 * SR), 0.02)), 0.8) * expdec(int(0.8 * SR), 0.25)
    parts.append(at(timp * 0.8, 0.9))
    sp = hp(noise(1.2), 7000) * expdec(int(1.2 * SR), 0.3) * 0.08
    parts.append(at(sp, 0.9))
    save_sfx("fanfare", mix(*parts), 0.3, 0.8)

    # Whoosh: band-passed noise sweeping up then down.
    d = 0.55
    n = noise(d)
    sweep = np.concatenate([np.linspace(400, 3000, int(d * SR * 0.6)), np.linspace(3000, 900, int(d * SR) - int(d * SR * 0.6))])
    out = np.zeros_like(n)
    for i in range(0, len(n), 512):
        seg = n[max(0, i - 256): i + 512]
        f = sweep[min(i, len(sweep) - 1)]
        y = bp(seg, f * 0.6, f * 1.6)
        out[i: i + 512] = y[-len(out[i: i + 512]):]
    e = np.sin(np.linspace(0, np.pi, len(out))) ** 2
    save_sfx("whoosh", out * e, 0.1, 0.6)

    # Miss (time ran out on a bubble): soft descending "bloop".
    d = 0.4
    f = np.linspace(midi(67), midi(55), int(d * SR))
    save_sfx("miss", sine(f, d) * env(int(d * SR), 0.01, 0.3, 0.0, 0.1) * 0.8, 0.1, 0.55)

    # Wrong answer: gentle low double buzz (not harsh: it's for kids).
    d = 0.16
    one = lp(saw_bl(midi(50), d, 8), 900) * env(int(d * SR), 0.005, 0.12, 0.2, 0.03)
    save_sfx("wrong", mix(one, at(one * 0.8, 0.17)), 0.08, 0.6)

    # Thud: brick placed in the house.
    d = 0.45
    body = sine(80 * (1 + 1.2 * expdec(int(d * SR), 0.015)), d) * expdec(int(d * SR), 0.09)
    click = lp(noise(d), 1800) * expdec(int(d * SR), 0.012)
    grit = bp(noise(d), 300, 1500) * expdec(int(d * SR), 0.05) * 0.4
    save_sfx("thud", body + 0.5 * click + grit, 0.12)

    # Jump: springy rising boing.
    d = 0.32
    f = midi(60) * 2 ** (np.linspace(0, 1, int(d * SR)) ** 0.5 * 1.0)
    f = f * (1 + 0.03 * np.sin(2 * np.pi * 18 * t_of(d)))
    save_sfx("jump", sine(f, d) * env(int(d * SR), 0.004, 0.28, 0.0, 0.05), 0.08, 0.6)

    # Meow: formant-filtered tone with a pitch arc.
    d = 0.6
    tt = np.linspace(0, 1, int(d * SR))
    f0 = 520 + 260 * np.sin(np.pi * tt ** 0.8) - 120 * tt
    src = np.zeros(int(d * SR))
    ph = 2 * np.pi * np.cumsum(f0) / SR
    for k in range(1, 18):
        src += np.sin(k * ph) / k
    e = np.sin(np.pi * np.clip(tt * 1.15, 0, 1)) ** 0.7
    v = bp(src, 700, 1300) * 0.7 + bp(src, 1600, 3200) * 0.5 + bp(src, 3500, 4500) * 0.2
    save_sfx("meow", v * e, 0.08, 0.6)

    # Bursts, one per world.
    # Sea: wet bubble pop with a rising "blub".
    for i in range(1, 4):
        d = 0.25
        f = midi(72 + 3 * i) * (1 + 1.4 * (1 - expdec(int(d * SR), 0.03)))
        x = sine(f, d) * expdec(int(d * SR), 0.05)
        x += 0.5 * hp(noise(d), 2500) * expdec(int(d * SR), 0.006)
        save_sfx("burst_sea_%d" % i, x, 0.2, 0.8)
    # Space: zappy laser sparkle.
    for i in range(1, 4):
        d = 0.4
        f = midi(96 - 2 * i) * expdec(int(d * SR), 0.12) + 200
        x = sine(f, d) * expdec(int(d * SR), 0.12) * 0.7
        x += fm_bell(midi(84 + i), d, 1.414, 3.0, 0.12) * 0.5
        save_sfx("burst_space_%d" % i, x, 0.35, 0.75)
    # Sky: balloon pop (sharp crack + rubber flap).
    for i in range(1, 4):
        d = 0.3
        crack = hp(noise(d), 800) * expdec(int(d * SR), 0.01 + 0.003 * i)
        flap = bp(noise(d), 200, 900) * expdec(int(d * SR), 0.05) * 0.4
        save_sfx("burst_sky_%d" % i, crack + flap, 0.18, 0.8)
    # Volcano: fiery whoomp.
    for i in range(1, 4):
        d = 0.55
        boom = sine(70 * (1 + 2 * expdec(int(d * SR), 0.03)), d) * expdec(int(d * SR), 0.15)
        roar = lp(noise(d), 1200 + 400 * i) * env(int(d * SR), 0.01, 0.4, 0.0, 0.1) * 0.6
        crackle = (rng.random(int(d * SR)) > 0.997) * rng.uniform(-1, 1, int(d * SR)) * expdec(int(d * SR), 0.2)
        save_sfx("burst_volcano_%d" % i, boom + roar + crackle * 0.7, 0.15, 0.8)
    # Arctic: ice crystal shatter (inharmonic bells + glassy noise).
    for i in range(1, 4):
        d = 0.8
        parts = [at(fm_bell(midi(n), 0.6, 3.73, 1.5, 0.12) * 0.4, j * 0.018) for j, n in enumerate([88 + i, 93 + i, 99 + i, 95 + i])]
        glass = hp(noise(0.3), 5000) * expdec(int(0.3 * SR), 0.03) * 0.5
        save_sfx("burst_arctic_%d" % i, mix(*parts, glass), 0.3, 0.75)


# ---------------------------------------------------------------- music

def kick(d=0.35):
    return sine(50 * (1 + 2.5 * expdec(int(d * SR), 0.02)), d) * expdec(int(d * SR), 0.11)


def snare(d=0.25):
    return (bp(noise(d), 1200, 7000) * expdec(int(d * SR), 0.05) * 0.6
            + sine(190, d) * expdec(int(d * SR), 0.04) * 0.4)


def hat(d=0.06):
    return hp(noise(d), 7000) * expdec(int(d * SR), 0.012)


def shaker(d=0.08):
    return bp(noise(d), 5000, 11000) * env(int(d * SR), 0.02, 0.05, 0, 0.01)


def pad_note(n, d, bright=1500, detune=0.12):
    f = midi(n)
    x = sum(saw_bl(f * 2 ** (c / 1200), d, 10) for c in (-detune * 50, 0, detune * 50)) / 3
    x = lp(x, bright)
    e = env(len(x), 0.4, 0.5, 0.8, 0.6, hold=max(0, d - 1.5))
    return x * e


def soft_bass(n, d):
    f = midi(n)
    x = sine(f, d) + 0.3 * sine(2 * f, d) + 0.1 * tri(f, d)
    return x * env(len(x), 0.01, 0.3, 0.6, 0.05, hold=max(0, d - 0.4))


def marimba(n, d=0.6):
    f = midi(n)
    return (sine(f, d) * expdec(int(d * SR), 0.25) + 0.25 * sine(4 * f, d) * expdec(int(d * SR), 0.04)
            + 0.1 * sine(10 * f, d) * expdec(int(d * SR), 0.01))


def kalimba(n, d=0.8):
    return fm_bell(midi(n), d, 5.4, 0.8, 0.3) * 0.8 + sine(midi(n), d) * expdec(int(d * SR), 0.35) * 0.4


def song(bpm, bars, chords, mel, lead, drums, pad_bright, wet, out, bass_oct=36, arp=None, pad_vol=0.18):
    """chords: list of root-position chord note lists (one per bar, cycled). mel: list of (beat, note, len)."""
    beat = 60.0 / bpm
    total = bars * 4 * beat
    n = int(total * SR)
    tail = int(2.5 * SR)
    L = np.zeros(n + tail)
    R = np.zeros(n + tail)

    def put(x, t0, pan=0.0, vol=1.0):
        i = int(t0 * SR)
        x = x[: len(L) - i] * vol
        L[i: i + len(x)] += x * np.sqrt(0.5 * (1 - pan))
        R[i: i + len(x)] += x * np.sqrt(0.5 * (1 + pan))

    for b in range(bars):
        ch = chords[b % len(chords)]
        t0 = b * 4 * beat
        for k, note in enumerate(ch):
            put(pad_note(note, 4 * beat + 0.4, pad_bright), t0, pan=(k - 1) * 0.5, vol=pad_vol)
        root = ch[0] % 12 + bass_oct
        for q in range(4):
            if q in (0, 2) or (q == 3 and b % 2):
                put(soft_bass(root + (7 if q == 3 else 0), beat * 0.9), t0 + q * beat, vol=0.35)
        if arp:
            seq = arp(ch)
            for s, note in enumerate(seq):
                put(arp_inst(note), t0 + s * beat / 2, pan=0.35 * np.sin(s), vol=0.16)
        if drums:
            for q in range(4):
                tq = t0 + q * beat
                if q in (0, 2):
                    put(kick(), tq, vol=0.55)
                if q in (1, 3):
                    put(snare(), tq, vol=0.22)
                for e in range(2):
                    put(hat() if drums == "hat" else shaker(), tq + e * beat / 2, pan=0.3, vol=0.12 if e else 0.08)
    for (bt, note, ln) in mel:
        put(lead(note, ln * beat + 0.3), bt * beat, pan=-0.1, vol=0.26)

    # Reverb, then fold the tail back over the start so the loop is seamless.
    wetL = signal.fftconvolve(L, reverb_ir(2.2, 4000))[: len(L)]
    wetR = signal.fftconvolve(R, reverb_ir(2.2, 4000))[: len(R)]
    L = L + wet * wetL
    R = R + wet * wetR
    st = np.stack([L, R], axis=1)
    looped = st[:n].copy()
    looped[: tail] += st[n:]
    looped = hp(looped.T, 35).T
    # Soft glue compression then limit.
    looped = np.tanh(looped / (np.max(np.abs(looped)) * 0.8)) * 0.8
    looped = norm(looped, 0.7)
    sf.write(os.path.join(OUT, "music_" + out + ".ogg"), looped.astype(np.float32), SR, format="OGG", subtype="VORBIS")


arp_inst = marimba


def updown(ch):
    up = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[0] + 24]
    return up + up[::-1]


def make_melody(chords, scale, bars, seed, density=0.6, base=72):
    r = np.random.default_rng(seed)
    mel = []
    prev = base
    for b in range(bars):
        ch = chords[b % len(chords)]
        phrase_end = b % 4 == 3
        bt = 0.0
        while bt < (2 if phrase_end else 4):
            ln = r.choice([0.5, 1.0, 1.0, 1.5, 2.0]) if not phrase_end else 2.0
            if r.random() < density or bt == 0:
                if bt == 0 or r.random() < 0.5:
                    cands = [c + 12 * o for c in ch for o in (1, 2) if 60 <= c + 12 * o <= 88]
                else:
                    cands = [s + 12 * o for s in scale for o in (5, 6, 7) if 60 <= s + 12 * o <= 88]
                cands.sort(key=lambda c: abs(c - prev) + r.random() * 3)
                note = cands[0] if abs(cands[0] - prev) > 0 or len(cands) < 2 else cands[1]
                mel.append((b * 4 + bt, int(note), ln))
                prev = note
            bt += ln
        if phrase_end:
            root = ch[0] % 12
            target = min([root + 12 * o for o in (5, 6, 7)], key=lambda c: abs(c - prev))
            mel.append((b * 4 + 2, int(target), 2.0))
            prev = target
    return mel


def make_music():
    global arp_inst
    MAJ = [0, 2, 4, 5, 7, 9, 11]
    # Menu: warm and calm, C - Am - F - G, kalimba lead.
    ch = [[48, 52, 55], [45, 48, 52], [41, 45, 48], [43, 47, 50]]
    arp_inst = marimba
    song(92, 16, ch, make_melody(ch, MAJ, 16, 1, 0.55), kalimba, None, 1300, 0.35, "menu", arp=updown, pad_vol=0.16)
    # Sea: flowing, Fmaj7 - Em7 - Dm7 - Cmaj7, plucks, shaker.
    ch = [[53, 57, 60, 64], [52, 55, 59, 62], [50, 53, 57, 60], [48, 52, 55, 59]]
    arp_inst = lambda n: pluck(midi(n), 0.7, 0.4)
    song(100, 16, ch, make_melody(ch, MAJ, 16, 2, 0.5), kalimba, "shaker", 1400, 0.4, "game_sea", arp=updown)
    # Space: dreamy, Am - F - C - G with FM bells and a wide pad.
    ch = [[45, 48, 52], [41, 45, 48], [48, 52, 55], [43, 47, 50]]
    arp_inst = lambda n: fm_bell(midi(n), 0.9, 1.414, 1.5, 0.3)
    song(96, 16, ch, make_melody(ch, MAJ, 16, 3, 0.45), lambda n, d: fm_bell(midi(n), d + 0.5, 2.0, 1.0, 0.6),
         "hat", 2200, 0.5, "game_space", arp=updown, pad_vol=0.2)
    # Sky: bouncy, G - D - Em - C, marimba, hats.
    ch = [[43, 47, 50], [38, 42, 45], [40, 43, 47], [36, 40, 43]]
    arp_inst = marimba
    song(116, 16, ch, make_melody(ch, MAJ, 16, 4, 0.65), kalimba, "hat", 1800, 0.3, "game_sky", arp=updown)
    # Volcano: punchy minor, Dm - Bb - C - A.
    ch = [[50, 53, 57], [46, 50, 53], [48, 52, 55], [45, 49, 52]]
    MIN = [2, 4, 5, 7, 9, 10, 0]
    arp_inst = lambda n: lp(saw_bl(midi(n), 0.3, 8), 2500) * expdec(int(0.3 * SR), 0.08)
    song(122, 16, ch, make_melody(ch, MIN, 16, 5, 0.6), lambda n, d: marimba(n, d) * 1.2, "hat", 1600, 0.3,
         "game_volcano", arp=updown, bass_oct=38)
    # Arctic: crystalline, Em - C - G - D with music-box bells.
    ch = [[40, 43, 47], [36, 40, 43], [43, 47, 50], [38, 42, 45]]
    arp_inst = lambda n: fm_bell(midi(n + 12), 0.8, 3.5, 1.2, 0.25) * 0.8
    song(90, 16, ch, make_melody(ch, MAJ, 16, 6, 0.5), kalimba, "shaker", 1200, 0.5, "game_arctic", arp=updown)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make_sfx()
    make_music()
    for f in sorted(os.listdir(OUT)):
        print(f, os.path.getsize(os.path.join(OUT, f)) // 1024, "KB")
