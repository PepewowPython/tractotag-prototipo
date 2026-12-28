"""Compone la música y los efectos del video, sin grabaciones ni muestras de otros. Uso: musica.py datos.json salida.wav"""
import json
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

R = 48000
d = json.load(open(sys.argv[1]))
P, dura = d['pulso'], d['dura']
N = int((dura + 0.5) * R)
azar = np.random.default_rng(7)
seco, sala, bombo_env = np.zeros((2, N)), np.zeros((2, N)), np.ones(N)


def filtro(s, f, tipo='low', orden=2):
    return sosfilt(butter(orden, f, tipo, fs=R, output='sos'), s)


def env(n, ataque, caida):
    t = np.arange(n) / R
    return np.minimum(1, t / max(ataque, 1e-4)) * np.exp(-t / caida)


def poner(s, t, vol=1.0, pan=0.0, eco=0.0):
    i = int(t * R)
    if i < 0 or i >= N:
        return
    s = s[: N - i] * vol
    for c, g in enumerate((np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4))):
        seco[c, i : i + len(s)] += s * g
        sala[c, i : i + len(s)] += s * g * eco


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def bombo():
    n = int(0.32 * R)
    t = np.arange(n) / R
    return np.sin(2 * np.pi * (48 * t + 6.5 * (1 - np.exp(-t / 0.022)))) * env(n, 0.001, 0.11) + filtro(azar.normal(size=n), 3000) * env(n, 0.0005, 0.004) * 0.3


def palma():
    n = int(0.25 * R)
    return filtro(filtro(azar.normal(size=n), 900, 'high'), 5200) * (env(n, 0.001, 0.055) + 0.5 * np.roll(env(n, 0.001, 0.02), int(0.012 * R)))


def platillo(c=0.022):
    n = int(0.12 * R)
    return filtro(azar.normal(size=n), 7500, 'high', 4) * env(n, 0.001, c)


def pulsada(m, c=0.22):
    """Cuerda corta, entre marimba y guitarra."""
    n = int(1.1 * R)
    t = np.arange(n) / R
    f = hz(m)
    return (np.sin(2 * np.pi * f * t + 1.6 * np.exp(-t / 0.05) * np.sin(2 * np.pi * 3 * f * t)) + 0.25 * np.sin(4 * np.pi * f * t) * np.exp(-t / 0.08)) * env(n, 0.002, c)


def bajo(m, largo):
    n = int(largo * R)
    t = np.arange(n) / R
    f = hz(m)
    s = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 7))
    return filtro(s, 420) * np.minimum(1, t / 0.006) * np.minimum(1, (largo - t) / 0.03) * np.exp(-t / 0.5)


def colchon(notas, largo, brillo=900):
    n = int(largo * R)
    t = np.arange(n) / R
    s = sum(((hz(m) * k * t + azar.random()) % 1) * 2 - 1 for m in notas for k in (0.996, 1.0, 1.005))
    return filtro(s / len(notas) / 3, brillo) * np.minimum(1, t / 0.25) * np.minimum(1, (largo - t) / 0.3)


ACORDES = [(38, (62, 65, 69, 72)), (34, (58, 62, 65, 69)), (41, (60, 65, 69, 72)), (36, (60, 64, 67, 74))]
MOTIVO = [(0, 3), (0.75, 2), (1.5, 1), (2, 3), (2.75, 0), (3.25, 2)]
esc = {e['id']: e for e in d['escenas']}
t_marca = esc['marca']['t0']
t_ritmo = t_marca + esc['marca']['dura']
sin = esc['05-sin-senal']
vuelve = next(s[0] for s in d['señales'] if s[1] == 'vuelve')
t_final = next(s[0] for s in d['señales'] if s[1] == 'final')
t_alarma = next(s[0] for s in d['señales'] if s[1] == 'alarma')
callado = lambda t: sin['t0'] - 0.01 <= t < vuelve
ultimo = lambda t: esc['cierre']['t0'] - 0.01 <= t < t_final - 0.01

# Gancho: motor grave, una llave que trinquetea y el latido cuando se vence.
n = int(t_marca * R)
t = np.arange(n) / R
motor = filtro(np.sign(np.sin(2 * np.pi * (36 * t + 0.6 * np.sin(2 * np.pi * 0.4 * t)))) + azar.normal(size=n) * 0.5, 150) * np.minimum(1, t / 0.15) * np.minimum(1, (t_marca - t) / 0.12)
poner(motor, 0, 0.2)
for k in range(int(t_alarma / P * 4)):
    m = int(0.02 * R)
    if k % 8 < 6:
        poner(filtro(azar.normal(size=m), 2600, 'high') * env(m, 0.0004, 0.004), k * P / 4, 0.26 if k % 2 else 0.4, 0.2, 0.15)
for k in range(int(t_alarma / P)):
    poner(bombo(), k * P, 0.5)
poner(bombo(), t_alarma, 1.0, 0, 0.9)
poner(colchon((38, 45, 53, 56), t_marca - t_alarma, 700), t_alarma, 0.5, 0, 0.5)
for k in range(1, int((t_marca - t_alarma) / P)):
    poner(bombo(), t_alarma + k * P, 0.55, 0, 0.3)
    poner(bombo(), t_alarma + (k + 0.3) * P, 0.35, 0, 0.3)

# Lo demás va por compases.
c, t0 = 0, t_marca
while t0 < t_final - 0.05:
    raiz, notas = ACORDES[c % 4]
    largo = min(4 * P, t_final - t0)
    quieto = callado(t0)
    poner(colchon(notas, largo + 0.25, 500 if quieto else 1100), t0, 0.34 if quieto else 0.26, 0, 0.5)
    for k in range(16):
        s = t0 + k * P / 4
        if s >= t_final - 0.02:
            break
        ritmo = s >= t_ritmo - 0.01 and not callado(s) and not ultimo(s)
        if ritmo and k % 4 == 0:
            poner(bombo(), s, 0.8)
            i = int(s * R)
            m = min(int(0.24 * R), N - i)
            bombo_env[i : i + m] = np.minimum(bombo_env[i : i + m], np.linspace(0.35, 1, m))
        if ritmo and k % 8 == 4:
            poner(palma(), s, 0.36, 0, 0.35)
        if ritmo:
            poner(platillo(0.05 if k % 4 == 2 else 0.018), s, 0.15 if k % 4 == 2 else 0.07, 0.25)
        if ritmo and k in (0, 3, 6, 8, 11, 14):
            poner(bajo(raiz, P * 0.62), s, 0.42)
    for b, j in MOTIVO:
        s = t0 + b * P
        if s < t_final - 0.02 and not ultimo(s):
            alto = 12 if c % 8 >= 4 else 0
            poner(pulsada(notas[j] + alto), s, 0.13 if callado(s) else 0.2, -0.3 + 0.2 * j, 0.45)
    t0 += 4 * P
    c += 1

# Cierre.
poner(bombo(), t_final, 1.0, 0, 0.8)
poner(colchon((41, 53, 60, 65, 69), dura - t_final + 0.4, 1200), t_final, 0.5, 0, 0.6)
for k, m in enumerate((65, 69, 72, 77, 81)):
    poner(pulsada(m, 0.5), t_final + k * P / 4, 0.24, -0.4 + 0.2 * k, 0.6)
    poner(pulsada(m, 0.4), t_final + 4 * P + k * P / 2, 0.12, 0.4 - 0.2 * k, 0.7)

musica = seco * bombo_env + np.stack([fftconvolve(sala[c], azar.normal(size=int(1.6 * R)) * env(int(1.6 * R), 0.002, 0.35) * 0.03)[:N] for c in range(2)])
seco, sala = np.zeros((2, N)), np.zeros((2, N))

# Efectos: lo que se toca suena.
for s in d['señales']:
    t, que = s[0], s[1]
    if que == 'toque':
        m = int(0.09 * R)
        q = np.arange(m) / R
        poner(np.sin(2 * np.pi * (900 * q + 9 * np.exp(-q / 0.012))) * env(m, 0.001, 0.018), t, 0.34)
    elif que == 'tecla':
        m = int(0.03 * R)
        poner(filtro(azar.normal(size=m), 1800, 'high') * env(m, 0.0004, 0.005), t, 0.3)
    elif que == 'escena' and t > 0:
        m = int(0.42 * R)
        q = np.linspace(0, 1, m)
        poner(filtro(filtro(azar.normal(size=m), 500, 'high'), 3500) * np.sin(np.pi * q) ** 2, t - 0.2, 0.13)
    elif que == 'corta':
        for k, m in enumerate((74, 69, 62)):
            poner(pulsada(m, 0.12), t + k * 0.09, 0.3, 0, 0.6)
    elif que == 'vuelve':
        for k, m in enumerate((62, 69, 74, 81)):
            poner(pulsada(m, 0.16), t + k * 0.08, 0.3, 0, 0.6)
efectos = seco + np.stack([fftconvolve(sala[c], azar.normal(size=int(0.8 * R)) * env(int(0.8 * R), 0.002, 0.2) * 0.03)[:N] for c in range(2)])

mezcla = np.tanh((musica * 0.95 + efectos) * 1.1)
q = np.arange(N) / R
mezcla *= np.minimum(1, np.maximum(0, (dura - q) / 0.6))
mezcla = mezcla[:, : int(dura * R)] / np.abs(mezcla).max() * 0.89
with wave.open(sys.argv[2], 'wb') as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(R)
    w.writeframes((mezcla.T * 32767).astype('<i2').tobytes())
