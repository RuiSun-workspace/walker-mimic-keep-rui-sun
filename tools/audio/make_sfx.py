"""Mimic Keep sound effects, synthesised from code (A10 Revision 25; written by Claude).

    python tools/audio/make_sfx.py            # writes godot/assets/audio/sfx/*.wav

Every effect is built from sine/square/saw oscillators, seeded white noise, simple one-pole filters and
envelopes, so the files are reproducible byte for byte and carry no third-party licence. 44.1 kHz, 16-bit mono,
peak-normalised to the level in LEVELS. Claude cannot hear audio: these are first drafts by description, and Rui
judges them by ear (evidence/a10-sound/listen.html).
"""
import json
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "godot" / "assets" / "audio" / "sfx"
rng = np.random.default_rng(7270)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def env_ad(n, attack, decay_tau):
    """Linear attack (s), then exponential decay with time constant decay_tau (s)."""
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    d = np.exp(-np.maximum(t - attack, 0.0) / decay_tau)
    return a * d


def fade_out(x, sec=0.02):
    k = min(len(x), int(SR * sec))
    x[-k:] *= np.linspace(1.0, 0.0, k)
    return x


def lowpass(x, cutoff):
    """One-pole low-pass; cutoff may be a number or an array (per-sample sweep)."""
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    a = np.exp(-2.0 * np.pi * c / SR)
    y = np.empty_like(x)
    s = 0.0
    for i in range(len(x)):
        s = (1.0 - a[i]) * x[i] + a[i] * s
        y[i] = s
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def noise(sec):
    return rng.uniform(-1.0, 1.0, int(SR * sec))


def sine(freq, sec, phase=0.0):
    f = np.broadcast_to(np.asarray(freq, dtype=float), (int(SR * sec),))
    return np.sin(2 * np.pi * np.cumsum(f) / SR + phase)


def square(freq, sec):
    return np.sign(sine(freq, sec))


def saw(freq, sec):
    f = np.broadcast_to(np.asarray(freq, dtype=float), (int(SR * sec),))
    ph = np.cumsum(f) / SR
    return 2.0 * (ph - np.floor(ph + 0.5))


def pad(x, sec):
    n = int(SR * sec)
    return np.concatenate([x, np.zeros(max(0, n - len(x)))])[:n]


def mix(*parts):
    n = max(len(p) for p in parts)
    return sum(pad(p, n / SR) for p in parts)


def bell(freqs, sec, tau, amps=None):
    amps = amps or [1.0] * len(freqs)
    t = t_axis(sec)
    return sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / (tau / (1 + i * 0.6))) for i, (f, a) in enumerate(zip(freqs, amps)))


# ---- the effects -----------------------------------------------------------------------------------------

def bow():           # a short bowstring twang with a soft air whoosh
    sec = 0.22
    t = t_axis(sec)
    pluck = sine(np.linspace(210, 160, len(t)), sec) * env_ad(len(t), 0.002, 0.05)
    pluck += 0.4 * sine(np.linspace(420, 320, len(t)), sec) * env_ad(len(t), 0.002, 0.03)
    whoosh = highpass(noise(sec), 1500) * env_ad(len(t), 0.01, 0.06) * 0.35
    return pluck + whoosh


def fire_hit():      # a soft whump and a crackling flare
    sec = 0.45
    n = int(SR * sec)
    body = lowpass(noise(sec), np.linspace(2500, 400, n)) * env_ad(n, 0.01, 0.12)
    crackle = np.zeros(n)
    for _ in range(14):
        i = rng.integers(0, int(n * 0.8))
        k = rng.integers(40, 160)
        m = int(min(k, n - i))
        crackle[i:i + m] += rng.uniform(0.4, 1.0) * rng.uniform(-1.0, 1.0, m) * np.exp(-np.arange(m) / 40)
    whump = sine(np.linspace(140, 70, n), sec) * env_ad(n, 0.005, 0.07)
    return body * 0.9 + highpass(crackle, 2000) * 0.5 + whump * 0.6


def ice_hit():       # a glassy clink with a cold shimmer
    sec = 0.5
    n = int(SR * sec)
    click = highpass(noise(0.01), 4000) * 0.8
    b = bell([2093, 3136, 4186, 5274], sec, 0.18, [1.0, 0.6, 0.45, 0.3])
    shimmer = highpass(noise(sec), 6000) * env_ad(n, 0.02, 0.15) * 0.15
    return mix(click, b * 0.7, shimmer)


def lightning_hit():  # a crackling electric zap
    sec = 0.3
    n = int(SR * sec)
    buzz = square(np.linspace(110, 60, n), sec) * 0.5 + saw(np.linspace(1900, 600, n), sec) * 0.3
    gate = (rng.uniform(0, 1, n // 220 + 1) > 0.35).repeat(220)[:n]
    zap = buzz * gate * env_ad(n, 0.002, 0.08)
    snap = highpass(noise(0.03), 3000) * 0.9
    return mix(snap, zap)


def thud():          # an arrow into straw: a dull soft thud
    sec = 0.16
    n = int(SR * sec)
    return lowpass(noise(sec), 900) * env_ad(n, 0.002, 0.04) * 1.2 + sine(np.linspace(170, 90, n), sec) * env_ad(n, 0.002, 0.03) * 0.6


def clank():         # an arrow off iron: a short inharmonic metal ring
    sec = 0.4
    return mix(highpass(noise(0.008), 3000) * 0.7, bell([612, 1347, 2121, 3305], sec, 0.12, [1.0, 0.7, 0.5, 0.3]) * 0.8)


def splash():        # an arrow into the water slime: a wet blip
    sec = 0.25
    n = int(SR * sec)
    blip = sine(np.linspace(900, 300, n), sec) * env_ad(n, 0.002, 0.04)
    drops = lowpass(highpass(noise(sec), 1200), 5000) * env_ad(n, 0.01, 0.06) * 0.4
    return blip * 0.8 + drops


def poof():          # an enemy falls apart: a puff of straw and air
    sec = 0.35
    n = int(SR * sec)
    return lowpass(noise(sec), np.linspace(3500, 300, n)) * env_ad(n, 0.01, 0.09) * 1.1


def gate_hit():      # the gate being struck: a low wooden knock
    sec = 0.3
    n = int(SR * sec)
    knock = sine(np.linspace(95, 60, n), sec) * env_ad(n, 0.003, 0.08)
    wood = bell([320, 515, 790], sec, 0.05, [1.0, 0.6, 0.4]) * 0.6
    return knock + wood + lowpass(noise(sec), 1200) * env_ad(n, 0.002, 0.03) * 0.5


def steam():         # fire meets ice: a short hiss
    sec = 0.45
    n = int(SR * sec)
    return highpass(noise(sec), np.linspace(2500, 5000, n)) * env_ad(n, 0.02, 0.14) * 0.9


def freeze():        # a slime freezes: a rising crystalline chirp
    sec = 0.4
    n = int(SR * sec)
    chirp = sine(np.linspace(900, 2600, n), sec) * env_ad(n, 0.01, 0.12) * 0.6
    return chirp + bell([2637, 3951], sec, 0.15, [0.5, 0.35])


def shatter():       # a frozen enemy shatters: breaking glass
    sec = 0.6
    n = int(SR * sec)
    out = np.zeros(n)
    for _ in range(18):
        i = rng.integers(0, int(n * 0.5))
        f = rng.uniform(2500, 7000)
        piece = bell([f, f * 1.47], 0.25, rng.uniform(0.03, 0.08), [1.0, 0.5])
        out[i:i + len(piece)] += piece[:n - i] * rng.uniform(0.3, 0.8)
    return out + highpass(noise(sec), 4000) * env_ad(n, 0.002, 0.07) * 0.5


def overload():      # a fiery burst: a short boom with crackle
    sec = 0.7
    n = int(SR * sec)
    boom = sine(np.linspace(90, 35, n), sec) * env_ad(n, 0.005, 0.18)
    roar = lowpass(noise(sec), np.linspace(4000, 300, n)) * env_ad(n, 0.005, 0.2)
    return boom * 0.9 + roar * 0.8


def storm():         # a lightning strike: crack then rumble
    sec = 1.3
    n = int(SR * sec)
    crack = highpass(noise(0.06), 2000) * 1.0
    rumble = lowpass(noise(sec), 220) * env_ad(n, 0.05, 0.45) * 2.2
    return mix(crack, rumble)


def card_offer():    # Mimi offers cards: a bright rising arpeggio
    notes = [523.25, 659.25, 783.99, 1046.5]
    out = np.zeros(int(SR * 0.8))
    for k, f in enumerate(notes):
        tone = bell([f, f * 2], 0.5, 0.18, [1.0, 0.3])
        i = int(SR * 0.07 * k)
        out[i:i + len(tone)] += tone[:len(out) - i] * 0.7
    return out


def card_pick():     # a card is taken: a two-note confirm
    a = bell([783.99, 1567.98], 0.25, 0.08, [1.0, 0.3])
    b = bell([1046.5, 2093.0], 0.35, 0.12, [1.0, 0.3])
    return mix(a, np.concatenate([np.zeros(int(SR * 0.08)), b]))


def ui_move():       # a menu focus move: a tiny tick
    sec = 0.05
    n = int(SR * sec)
    return sine(1800, sec) * env_ad(n, 0.001, 0.012)


def ui_confirm():    # a menu choice: a short soft blip
    sec = 0.14
    n = int(SR * sec)
    return sine(np.linspace(880, 1320, n), sec) * env_ad(n, 0.002, 0.04)


def element_switch():  # Space: a quick swish
    sec = 0.12
    n = int(SR * sec)
    return lowpass(highpass(noise(sec), 800), np.linspace(1500, 6000, n)) * env_ad(n, 0.02, 0.03) * 0.8


def boss_warning():  # a boss is coming: two low horn notes
    sec = 1.1
    n = int(SR * sec)
    t = t_axis(sec)
    vib = 1.0 + 0.004 * np.sin(2 * np.pi * 5 * t)
    horn = (saw(110 * vib, sec) * 0.5 + saw(165 * vib, sec) * 0.3)
    horn = lowpass(horn, 1200) * np.minimum(t / 0.15, 1.0) * np.exp(-np.maximum(t - 0.6, 0) / 0.2)
    return horn


def boss_appear():   # a boss enters: a drum hit and a low swell
    sec = 1.2
    n = int(SR * sec)
    drum = sine(np.linspace(70, 40, n), sec) * env_ad(n, 0.003, 0.25)
    swell = lowpass(saw(55, sec) + saw(82.5, sec) * 0.6, 600) * np.minimum(t_axis(sec) / 0.4, 1.0) * np.exp(-t_axis(sec) / 0.9)
    return drum * 1.0 + swell * 0.4


def win():           # a short major fanfare
    notes = [(523.25, 0.0), (659.25, 0.12), (783.99, 0.24), (1046.5, 0.40)]
    out = np.zeros(int(SR * 1.4))
    for f, at in notes:
        tone = lowpass(saw(f, 0.8), 2500) * env_ad(int(SR * 0.8), 0.01, 0.25)
        i = int(SR * at)
        out[i:i + len(tone)] += tone[:len(out) - i] * 0.5
    return out


def lose():          # a falling minor phrase
    notes = [(392.0, 0.0), (311.13, 0.22), (261.63, 0.44), (196.0, 0.70)]
    out = np.zeros(int(SR * 1.6))
    for f, at in notes:
        tone = lowpass(saw(f, 0.9), 1500) * env_ad(int(SR * 0.9), 0.02, 0.3)
        i = int(SR * at)
        out[i:i + len(tone)] += tone[:len(out) - i] * 0.5
    return out


EFFECTS = {
    "bow": (bow, -14), "fire_hit": (fire_hit, -10), "ice_hit": (ice_hit, -11), "lightning_hit": (lightning_hit, -12),
    "thud": (thud, -10), "clank": (clank, -12), "splash": (splash, -11), "poof": (poof, -12),
    "gate_hit": (gate_hit, -9), "steam": (steam, -12), "freeze": (freeze, -12), "shatter": (shatter, -11),
    "overload": (overload, -8), "storm": (storm, -7), "card_offer": (card_offer, -9), "card_pick": (card_pick, -9),
    "ui_move": (ui_move, -16), "ui_confirm": (ui_confirm, -12), "element_switch": (element_switch, -14),
    "boss_warning": (boss_warning, -8), "boss_appear": (boss_appear, -7), "win": (win, -8), "lose": (lose, -8),
}


def write(name, x, peak_db):
    x = np.asarray(x, dtype=float)
    x = fade_out(x - np.mean(x))
    x = x / max(1e-9, np.abs(x).max()) * (10 ** (peak_db / 20))
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    return path, len(x) / SR


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    report = {}
    for name, (fn, peak) in EFFECTS.items():
        path, dur = write(name, fn(), peak)
        report[name] = {"file": f"godot/assets/audio/sfx/{name}.wav", "seconds": round(dur, 3), "peak_dbfs": peak}
        print(f"{name:15s} {dur:5.2f} s  peak {peak} dBFS")
    (Path(__file__).resolve().parents[2] / "evidence" / "a10-sound" / "sfx-report.json").write_text(json.dumps(report, indent=1), encoding="utf-8")


if __name__ == "__main__":
    main()
