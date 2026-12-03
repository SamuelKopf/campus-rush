"""Gera a trilha (baião em 3 camadas, uma por fase) e os efeitos sonoros do Campus Rush.
Tudo sintetizado aqui, sem amostras externas.  Uso: python3 gerar_audio.py ../assets/audio"""
import sys, os, wave, subprocess
import numpy as np
from scipy.signal import lfilter, butter

SR = 44100
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

BPM = 120
BEAT = 60 / BPM          # semínima
BAR = 4 * BEAT           # 2 s
NBARS = 16
LEN = NBARS * BAR        # 32 s de loop


def mtof(m): return 440 * 2 ** ((m - 69) / 12)
def env_adsr(n, a=0.01, d=0.05, s=0.7, r=0.08):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n); e[:na] = np.linspace(0, 1, na)
    nd = min(nd, n - na); e[na:na + nd] = np.linspace(1, s, nd)
    nr = min(nr, n); e[n - nr:] *= np.linspace(1, 0, nr)
    return e
def lp(x, fc, order=2):
    b, a = butter(order, fc / (SR / 2)); return lfilter(b, a, x)
def hp(x, fc, order=2):
    b, a = butter(order, fc / (SR / 2), 'high'); return lfilter(b, a, x)
def bp(x, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], 'band'); return lfilter(b, a, x)
def saw(f, t): return 2 * ((f * t) % 1) - 1


# ---------------- instrumentos ----------------
def sanfona(f, dur, vol=0.22):
    n = int(dur * SR); t = np.arange(n) / SR
    trem = 1 + 0.06 * np.sin(2 * np.pi * 5.5 * t)
    x = (saw(f * 2 ** (4 / 1200), t) + saw(f * 2 ** (-4 / 1200), t) + 0.4 * np.sign(np.sin(2 * np.pi * 2 * f * t)))
    x = lp(x, 2600) * trem * env_adsr(n, 0.015, 0.06, 0.8, 0.05)
    return x * vol
def flauta(f, dur, vol=0.16):
    n = int(dur * SR); t = np.arange(n) / SR
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5 * t) * np.clip(t * 3, 0, 1)
    x = np.sin(2 * np.pi * np.cumsum(f * vib) / SR) + 0.15 * np.sin(4 * np.pi * np.cumsum(f * vib) / SR)
    x += 0.04 * bp(rng.standard_normal(n), f, f * 3)
    return x * env_adsr(n, 0.04, 0.05, 0.85, 0.08) * vol
def baixo(f, dur, vol=0.35):
    n = int(dur * SR); t = np.arange(n) / SR
    x = np.tanh(1.6 * np.sin(2 * np.pi * f * t)) * np.exp(-t * 3)
    return x * env_adsr(n, 0.005, 0.02, 1, 0.04) * vol
def zabumba(forte=True):
    n = int(0.35 * SR); t = np.arange(n) / SR
    if forte:
        f = 55 + 70 * np.exp(-t * 30)
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * 0.8
        x += 0.15 * lp(rng.standard_normal(n), 900) * np.exp(-t * 60)
    else:  # bacalhau (aro) da zabumba
        x = 0.35 * bp(rng.standard_normal(n), 1800, 5000) * np.exp(-t * 55)
        x += 0.15 * np.sin(2 * np.pi * 380 * t) * np.exp(-t * 40)
    return x
def triangulo(aberto):
    d = 0.5 if aberto else 0.06
    n = int(d * SR); t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * fr * t) * a for fr, a in [(4200, 1), (5600, .7), (7100, .5), (9300, .3)])
    return x * np.exp(-t * (7 if aberto else 70)) * 0.05
def agogo(alto):
    n = int(0.25 * SR); t = np.arange(n) / SR; f = 980 if alto else 740
    x = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t)) * np.exp(-t * 18)
    return x * 0.08
def palma():
    n = int(0.18 * SR); t = np.arange(n) / SR
    x = bp(rng.standard_normal(n), 900, 3500)
    e = np.exp(-t * 35) + 0.6 * np.exp(-np.maximum(t - 0.012, 0) * 45) * (t > 0.012)
    return x * e * 0.22


def poe(buf, t0, x):
    i = int(round(t0 * SR)); j = min(i + len(x), len(buf))
    buf[i:j] += x[:j - i]


# ---------------- arranjo ----------------
# Acordes por compasso (2 s): G G C C D7 D7 G G | G G C C D7 D7 G G
RAIZ = {'G': 43, 'C': 48, 'D': 50}
TRIADE = {'G': [67, 71, 74], 'C': [64, 67, 72], 'D': [66, 69, 72]}
ACORDES = ['G', 'G', 'C', 'C', 'D', 'D', 'G', 'G'] * 2
MEL_A = [
    [(0.75, 74), (0.25, 71), (0.5, 74), (0.5, 79), (0.75, 77), (0.25, 76), (1, 74)],
    [(0.5, 71), (0.5, 74), (0.5, 79), (0.5, 77), (1, 76), (1, 74)],
    [(0.75, 76), (0.25, 72), (0.5, 76), (0.5, 79), (0.75, 77), (0.25, 76), (1, 72)],
    [(0.5, 72), (0.5, 76), (0.5, 79), (0.5, 81), (2, 79)],
    [(0.75, 78), (0.25, 74), (0.5, 78), (0.5, 81), (0.75, 84), (0.25, 81), (1, 78)],
    [(0.5, 81), (0.5, 78), (0.5, 76), (0.5, 72), (2, 74)],
    [(0.75, 71), (0.25, 74), (0.5, 79), (0.5, 77), (0.5, 76), (0.5, 74), (1, 71)],
    [(1, 79), (0.5, -1), (0.5, 74), (2, 79)],
]
MEL = MEL_A[:6] + [
    [(0.5, 74), (0.5, 76), (0.5, 78), (0.5, 81), (1, 84), (1, 81)],
    [(2, 79), (2, -1)],
]
MELODIA = MEL_A + MEL

TAIL = 1.0
N = int((LEN + TAIL) * SR)
s1, s2, s3 = np.zeros(N), np.zeros(N), np.zeros(N)

for b in range(NBARS):
    t0 = b * BAR; ac = ACORDES[b]
    # zabumba: forte em 0 e 0,75; aro em 1 (a cada 2 tempos)
    for h in (0, 2):
        poe(s1, t0 + h * BEAT, zabumba(True))
        poe(s1, t0 + (h + 0.75) * BEAT, zabumba(True) * 0.6)
        poe(s1, t0 + (h + 1) * BEAT, zabumba(False))
    # triângulo em semicolcheias (aberto no contratempo)
    for k in range(16):
        poe(s1, t0 + k * BEAT / 4, triangulo(k % 4 == 2))
    # baixo: raiz, raiz, quinta
    r = RAIZ[ac]
    for h in (0, 2):
        poe(s1, t0 + h * BEAT, baixo(mtof(r), 0.7 * BEAT))
        poe(s1, t0 + (h + 0.75) * BEAT, baixo(mtof(r), 0.25 * BEAT))
        poe(s1, t0 + (h + 1) * BEAT, baixo(mtof(r + 7), 0.9 * BEAT))
    # melodia de sanfona
    tt = t0
    for d, m in MELODIA[b]:
        if m > 0: poe(s1, tt, sanfona(mtof(m), d * BEAT * 0.95))
        tt += d * BEAT
    # camada 2: acordes de sanfona no contratempo + agogô
    for k in range(4):
        for m in TRIADE[ac]:
            poe(s2, t0 + (k + 0.5) * BEAT, sanfona(mtof(m - 12), 0.22 * BEAT, 0.07))
    for k, alto in [(0, 1), (0.5, 0), (1.5, 1), (2, 0), (2.5, 1), (3.5, 0)]:
        poe(s2, t0 + k * BEAT, agogo(alto))
    # camada 3: flauta uma oitava acima (dobra a melodia) + palmas em 2 e 4
    tt = t0
    for d, m in MELODIA[b]:
        if m > 0: poe(s3, tt, flauta(mtof(m + 12), d * BEAT * 0.9))
        tt += d * BEAT
    for k in (1, 3):
        poe(s3, t0 + k * BEAT, palma())


def fechar_loop(x):
    n = int(LEN * SR)
    y = x[:n].copy(); y[:N - n] += x[n:]
    return y


def salvar_wav(nome, x, stereo=False):
    x = np.clip(x, -1, 1)
    pcm = (x * 32767).astype(np.int16)
    with wave.open(nome, 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes(pcm.tobytes())


pico = max(np.abs(s1 + s2 + s3).max(), 1e-6)
ganho = 0.85 / pico
for i, s in enumerate((s1, s2, s3), 1):
    tmp = f"/tmp/musica_{i}.wav"
    salvar_wav(tmp, fechar_loop(s) * ganho)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5",
                    os.path.join(OUT, f"musica_camada{i}.ogg")], check=True)


# ---------------- efeitos ----------------
def tom(f, d, forma='sin', dec=8.0, vol=0.5):
    n = int(d * SR); t = np.arange(n) / SR
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, (n,)) if np.isscalar(f) else f) / SR
    x = np.sin(ph) if forma == 'sin' else (np.sign(np.sin(ph)) * 0.5 if forma == 'quad' else (2 * ((ph / (2 * np.pi)) % 1) - 1) * 0.5)
    return x * np.exp(-t * dec) * env_adsr(n, 0.003, 0.01, 1, 0.02) * vol
def seq(partes, total=None):
    fim = max(t0 + len(x) / SR for t0, x in partes)
    buf = np.zeros(int((total or fim) * SR) + 10)
    for t0, x in partes: poe(buf, t0, x)
    return buf
def sino(f, d=0.5, vol=0.35):
    return tom(f, d, dec=7, vol=vol) + tom(f * 2.01, d, dec=11, vol=vol * 0.35) + tom(f * 3.03, d, dec=16, vol=vol * 0.15)
def metal(f, d, vol=0.3):  # "metais" de fanfarra
    n = int(d * SR); t = np.arange(n) / SR
    x = lp(saw(f, t) + saw(f * 1.003, t), 3000)
    return x * env_adsr(n, 0.03, 0.08, 0.75, 0.12) * vol * 0.5

sfx = {}
n = int(0.07 * SR); t = np.arange(n) / SR
sfx['clique'] = np.sin(2 * np.pi * np.cumsum(700 * np.exp(-t * 25) + 250) / SR) * np.exp(-t * 45) * 0.5
sfx['botao'] = tom(1200, 0.04, dec=80, vol=0.25) + 0.1 * bp(rng.standard_normal(int(0.04 * SR)), 2000, 6000) * np.exp(-np.arange(int(0.04 * SR)) / SR * 90)
sfx['moeda'] = seq([(0, tom(1976, 0.08, 'quad', 30, 0.18)), (0.06, tom(2637, 0.3, 'quad', 12, 0.18))])
nz = int(0.15 * SR)
sfx['compra'] = seq([(0, 0.25 * hp(rng.standard_normal(nz), 3000) * np.exp(-np.arange(nz) / SR * 30)),
                     (0.05, sino(1568, 0.5, 0.25)), (0.05, sino(1976, 0.5, 0.2)), (0.05, sino(2349, 0.5, 0.15))])
sfx['desbloqueio'] = seq([(0, tom(400, 0.06, 'quad', 40, 0.25)), (0.08, sino(784)), (0.18, sino(988)), (0.28, sino(1175)), (0.38, sino(1568, 0.7))])
th = int(0.2 * SR); tt = np.arange(th) / SR
carimbo = np.sin(2 * np.pi * np.cumsum(90 * np.exp(-tt * 10) + 50) / SR) * np.exp(-tt * 18) * 0.7
sfx['gerente'] = seq([(0, sino(1047, 0.4)), (0.15, sino(1319, 0.6)), (0.45, carimbo)])
ln = int(0.7 * SR); tl = np.arange(ln) / SR
f_sw = 300 * 2 ** (tl * 4.3)
sfx['melhoria'] = seq([(0, tom(f_sw, 0.7, 'quad', 2.5, 0.16) * np.clip(tl * 10, 0, 1)), (0.55, sino(2093, 0.6, 0.3))])
sfx['conquista'] = seq([(0, metal(523, 0.15)), (0.13, metal(659, 0.15)), (0.26, metal(784, 0.15)), (0.39, metal(1047, 0.6)),
                        (0.39, sino(2093, 0.8, 0.15))])
pancada = lambda: np.sin(2 * np.pi * np.cumsum(260 * np.exp(-np.arange(int(0.15 * SR)) / SR * 20) + 120) / SR) * np.exp(-np.arange(int(0.15 * SR)) / SR * 30) * 0.6 + 0.2 * bp(rng.standard_normal(int(0.15 * SR)), 1500, 5000) * np.exp(-np.arange(int(0.15 * SR)) / SR * 50)
sfx['construcao'] = seq([(0, pancada()), (0.22, pancada()), (0.44, pancada()), (0.7, sino(1175, 0.5)), (0.8, sino(1568, 0.8))])
sfx['fase'] = seq([(0, metal(392, 0.2)), (0.18, metal(523, 0.2)), (0.36, metal(659, 0.2)), (0.54, metal(784, 0.9)),
                   (0.54, metal(523, 0.9, 0.2)), (0.54, metal(659, 0.9, 0.2)), (0.54, zabumba(True))])
sfx['erro'] = seq([(0, tom(220, 0.12, 'quad', 10, 0.2)), (0.12, tom(165, 0.2, 'quad', 8, 0.2))])

for nome, x in sfx.items():
    x = x / max(np.abs(x).max(), 1e-6) * 0.8
    salvar_wav(os.path.join(OUT, f"{nome}.wav"), x)
print("ok:", sorted(os.listdir(OUT)))
