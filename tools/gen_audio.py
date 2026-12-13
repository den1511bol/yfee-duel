# Yfee Duel — генерация звуков и музыки кодом. Разработчик: @yfeeeee
import numpy as np, wave, os
SR = 22050
out = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = np.random.default_rng(7)

def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1
    x = x / m * gain
    with wave.open(os.path.join(out, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())

def t(d): return np.arange(int(SR * d)) / SR
def env(d, a=0.005, r=None):
    n = int(SR * d); e = np.ones(n)
    na = max(1, int(SR * a)); e[:na] = np.linspace(0, 1, na)
    r = r or d * 0.8; nr = int(SR * r); e[-nr:] *= np.linspace(1, 0, nr) ** 2
    return e
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lp(x, k):
    y = np.convolve(x, np.ones(k) / k, mode='same'); return y
def sweep(d, f0, f1):
    tt = t(d); f = f0 * (f1 / f0) ** (tt / d); return np.sin(2 * np.pi * np.cumsum(f) / SR)

save('hit', (lp(noise(.14), 6) * 0.8 + sweep(.14, 220, 60)) * env(.14, .002))
save('heavy', (lp(noise(.22), 10) * 0.9 + sweep(.22, 150, 40) * 1.2) * env(.22, .002))
save('crit', (noise(.25) * 0.5 + sweep(.25, 600, 90) + sweep(.25, 1200, 300) * .4) * env(.25, .001))
save('block', (np.sin(2 * np.pi * 900 * t(.12)) * .4 + noise(.12) * .6) * env(.12, .001, .1))
save('parry', (np.sin(2 * np.pi * 1500 * t(.3)) + np.sin(2 * np.pi * 2250 * t(.3)) * .5) * env(.3, .001))
save('swing', lp(noise(.2), 14) * env(.2, .06, .15) * np.linspace(.3, 1, int(SR * .2)))
save('jump', sweep(.15, 300, 600) * env(.15, .005, .1) * 0.6)
save('dodge', lp(noise(.25), 20) * env(.25, .08, .17) * 0.8)
save('magic', (sweep(.45, 200, 900) + np.sin(2 * np.pi * 1200 * t(.45)) * .3) * env(.45, .02))
save('special', (sweep(.9, 60, 20) * 1.2 + lp(noise(.9), 30) * np.linspace(0, 1, int(SR * .9)) ** 2) * env(.9, .3, .4))
save('ko', (sweep(.7, 180, 30) + lp(noise(.7), 18) * .5) * env(.7, .005, .6))
def note(f, d, a=.01, r=None):
    tt = t(d); return (np.sin(2 * np.pi * f * tt) + .4 * np.sin(2 * np.pi * 2 * f * tt)) * env(d, a, r)
save('gong', (note(110, 1.6, .005, 1.5) + note(165, 1.6, .005, 1.5) * .6 + lp(noise(1.6), 4) * .1 * env(1.6, .002, 1.4)))
win = np.concatenate([note(f, .18) for f in (392, 494, 587)] + [note(784, .6, .01, .55)])
save('win', win)
lose = np.concatenate([note(f, .3) for f in (330, 262, 196)] + [note(147, .8, .01, .75)])
save('lose', lose)
save('coin', np.concatenate([note(988, .07, .002), note(1319, .25, .002, .24)]))
save('click', np.sin(2 * np.pi * 700 * t(.04)) * env(.04, .001, .035))
save('buy', np.concatenate([note(523, .08), note(659, .08), note(784, .2, .005, .18)]))

# Фоновая музыка: 16 тактов, минорная пентатоника, барабан + бас + мелодия (≈ 25 с, зацикливается)
bpm = 96; beat = 60 / bpm; bars = 8; total = bars * 4 * beat
n = int(SR * total); mus = np.zeros(n)
def add(x, at):
    i = int(SR * at); j = min(n, i + len(x)); mus[i:j] += x[:j - i]
pent = [220.0, 261.63, 293.66, 329.63, 392.0, 440.0, 523.25]
bass_roots = [110.0, 110.0, 87.31, 98.0] * 2
mel = [0, 2, 4, 2, 3, 2, 0, -1, 0, 2, 4, 5, 4, 2, 3, 0]
for b in range(bars * 4):
    at = b * beat
    add(lp(noise(.16), 8) * env(.16, .001) * .8 + sweep(.16, 120, 45), at) if b % 2 == 0 else None
    add(lp(noise(.08), 3) * env(.08, .001) * .35, at + beat / 2)
    if b % 4 in (1, 3): add(lp(noise(.1), 2) * env(.1, .001) * .5, at)
    add(note(bass_roots[b // 4] , beat * .9, .01, beat * .8) * .5, at)
for k, m in enumerate(mel * (bars * 4 // len(mel) + 1)):
    if k >= bars * 8: break
    if m < 0: continue
    f = pent[m % 7] * (2 if m >= 7 else 1)
    add(note(f * 2, beat * .8, .01, beat * .7) * .22, k * beat / 2 * 1.0)
mus = mus / (np.max(np.abs(mus)) or 1) * .5
fade = int(SR * .05); mus[:fade] *= np.linspace(0, 1, fade); mus[-fade:] *= np.linspace(1, 0, fade)
save('music', mus, 0.6)
print('ok')
