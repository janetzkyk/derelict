# Schrittgeräusche je Untergrund (DERELICT). Offline-Werkzeug, läuft nicht im Spiel.
# Leitet aus den CC0-Aufnahmen player_step_metal_* (Thimras) und player_step_soft_*
# (GboxMikeFozzy) Varianten für Fliesen, Riffelblech und Gitterrost ab und legt
# synthetische Schichten darüber (Klick, Plattenresonanz, Stabklappern, Schacht-Hall).
# Fester Seed -> gleiche Dateien bei jedem Lauf.
# Aufruf: python3 tools/footstep_render.py assets/audio/sfx assets/audio/sfx
# Benötigt: numpy, scipy
import sys, glob, os, wave
import numpy as np
from scipy import signal

SR = 48000
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(4711)

def load(p):
    w = wave.open(p); d = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    return d

def save(p, x, rms_db, peak_max_db=-1.0):
    # Auf Ziel-RMS der Originale ziehen (gleiche Lautheit), Spitzen auf peak_max_db begrenzen.
    rms = np.sqrt(np.mean(x ** 2)) + 1e-9
    x = x * (10 ** (rms_db / 20.0)) / rms
    peak = np.max(np.abs(x)); lim = 10 ** (peak_max_db / 20.0)
    if peak > lim:
        x = x * (lim / peak)
    fade = int(SR * 0.004)
    x[-fade:] *= np.linspace(1, 0, fade)
    w = wave.open(p, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes()); w.close()

def stats(x):
    return 20*np.log10(np.max(np.abs(x))+1e-9), 20*np.log10(np.sqrt(np.mean(x**2))+1e-9)

def pad(x, seconds):
    n = int(SR * seconds)
    return np.concatenate([x, np.zeros(max(0, n - len(x)), np.float32)])[:max(n, len(x))]

def resample(x, factor):
    # factor > 1 = höher/kürzer
    n = int(len(x) / factor)
    return signal.resample(x, n).astype(np.float32)

def bp(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype='band', fs=SR, output='sos'); return signal.sosfilt(sos, x).astype(np.float32)
def hp(x, f, order=2):
    sos = signal.butter(order, f, btype='high', fs=SR, output='sos'); return signal.sosfilt(sos, x).astype(np.float32)
def lp(x, f, order=2):
    sos = signal.butter(order, f, btype='low', fs=SR, output='sos'); return signal.sosfilt(sos, x).astype(np.float32)

def env_of(x, ms=3):
    k = int(SR * ms / 1000); e = np.convolve(np.abs(x), np.ones(k) / k, mode='same'); return e / (e.max() + 1e-9)

def modes(n, freqs, decays, amps, onset=0):
    t = np.arange(n) / SR; y = np.zeros(n, np.float32)
    for f, d, a in zip(freqs, decays, amps):
        ph = rng.uniform(0, 2*np.pi)
        y += a * np.sin(2*np.pi*f*t + ph) * np.exp(-t / d)
    y[:onset] = 0
    return np.roll(y, onset).astype(np.float32)

def burst(n, at, length, lo, hi, amp):
    y = np.zeros(n, np.float32); L = int(SR * length); s = int(SR * at)
    if s >= n: return y
    b = rng.standard_normal(L).astype(np.float32) * np.exp(-np.arange(L) / (L / 5))
    b = bp(b, lo, hi); e = min(n, s + L); y[s:e] += b[:e - s] * amp; return y

def comb(x, delay_ms, fb, mix):
    d = int(SR * delay_ms / 1000); y = x.copy()
    for i in range(d, len(y)): y[i] += fb * y[i - d]
    return (x * (1 - mix) + y * mix).astype(np.float32)

metal = [load(p) for p in sorted(glob.glob(os.path.join(src, 'player_step_metal_*.wav')))]
soft = [load(p) for p in sorted(glob.glob(os.path.join(src, 'player_step_soft_*.wav')))]

ref_metal = [stats(x) for x in metal]; ref_soft = [stats(x) for x in soft]
print('metal peak/rms', np.mean([r[0] for r in ref_metal]), np.mean([r[1] for r in ref_metal]))
print('soft  peak/rms', np.mean([r[0] for r in ref_soft]), np.mean([r[1] for r in ref_soft]))

WALK_N, SOFT_N = 6, 4

# --- Fliesen (Medbay): harter, kurzer Absatz-Klick, wenig Metall-Nachklang ---
def tile(base, soft_mode):
    x = resample(base, rng.uniform(1.08, 1.16))
    x = hp(x, 700 if not soft_mode else 350)
    x = pad(x, 0.16 if not soft_mode else 0.3)
    n = len(x)
    e = env_of(x)
    x = x * np.clip(np.exp(-np.arange(n) / (SR * (0.035 if not soft_mode else 0.08))) * 1.6, 0, 1)
    click = burst(n, 0.0, 0.010, 2200, 6000, 0.9 if not soft_mode else 0.25)
    heel = burst(n, rng.uniform(0.045, 0.07), 0.008, 1800, 5000, 0.45 if not soft_mode else 0.12)
    ring = modes(n, [2650 * rng.uniform(0.95, 1.05), 4100 * rng.uniform(0.95, 1.05)], [0.012, 0.008], [0.12, 0.07])
    return x + click + heel + ring * (1.0 if not soft_mode else 0.3)

# --- Riffelblech (Engineering): schwerer, tiefer Metallschlag mit Plattenresonanz ---
def plate(base, soft_mode):
    x = resample(base, rng.uniform(0.80, 0.88))
    x = lp(x, 5200)
    x = pad(x, 0.32 if not soft_mode else 0.36)
    n = len(x)
    k = rng.uniform(0.96, 1.04)
    res = modes(n, [k*212, k*468, k*731, k*1186, k*1690], [0.11, 0.08, 0.06, 0.045, 0.03], [0.30, 0.22, 0.16, 0.10, 0.06])
    thud = modes(n, [68 * rng.uniform(0.95, 1.05)], [0.05], [0.55])
    g = 1.0 if not soft_mode else 0.35
    return x + res * g + thud * g

# --- Gitterrost (Wartungsschacht): Klappern der Stäbe, hohler Schacht-Nachklang ---
def grate(base, soft_mode):
    x = resample(base, rng.uniform(0.94, 1.04))
    x = pad(x, 0.34 if not soft_mode else 0.38)
    n = len(x)
    y = x.copy()
    clicks = rng.integers(3, 6) if not soft_mode else 2
    t = 0.012
    for _ in range(clicks):
        t += rng.uniform(0.012, 0.035)
        y += burst(n, t, 0.006, 2500, 7500, rng.uniform(0.25, 0.5) * (1.0 if not soft_mode else 0.35))
    k = rng.uniform(0.95, 1.05)
    y += modes(n, [k*1530, k*2310, k*3480], [0.035, 0.025, 0.018], [0.10, 0.08, 0.05]) * (1.0 if not soft_mode else 0.3)
    y = comb(y, rng.uniform(4.5, 6.5), 0.55, 0.6)
    y += modes(n, [112 * k], [0.07], [0.35 if not soft_mode else 0.15])
    return y

# Ziel-Lautheit (RMS dBFS) relativ zu den Originalen (Metall -24,5, weich -25,9):
# Gitter etwas lauter, Fliesen etwas leiser.
WALK_RMS = {'tile': -26.0, 'plate': -23.5, 'grate': -22.5}
SOFT_RMS = {'tile': -28.0, 'plate': -26.5, 'grate': -25.0}
recipes = {'tile': tile, 'plate': plate, 'grate': grate}
for name, fn in recipes.items():
    for i in range(WALK_N):
        base = metal[(i * 2 + (0 if name == 'tile' else 1 if name == 'plate' else 0)) % len(metal)]
        y = fn(base, False)
        save(os.path.join(out, 'player_step_%s_%02d.wav' % (name, i + 1)), y, WALK_RMS[name])
    for i in range(SOFT_N):
        y = fn(soft[i % len(soft)], True)
        save(os.path.join(out, 'player_step_%s_soft_%02d.wav' % (name, i + 1)), y, SOFT_RMS[name])

for p in sorted(glob.glob(os.path.join(out, '*.wav'))):
    x = load(p); print(os.path.basename(p), '%.3fs' % (len(x)/SR), 'peak %.1f rms %.1f' % stats(x))
