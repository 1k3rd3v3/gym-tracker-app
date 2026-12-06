#!/usr/bin/env python3
"""Sintetiza los sonidos de TechLift (WAV 44,1 kHz, 16 bits, mono): suaves, cortos y sin estridencias."""
import math, struct, wave, pathlib
SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[1] / 'assets/sounds'

def tone(f, dur, amp=0.5, attack=0.004, decay=None, harm=(1.0, 0.18, 0.06)):
    n = int(SR * dur); out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / attack) * (math.exp(-t / decay) if decay else max(0.0, 1 - t / dur) ** 1.5)
        v = sum(a * math.sin(2 * math.pi * f * (k + 1) * t) for k, a in enumerate(harm))
        out.append(amp * env * v)
    return out
def silence(d): return [0.0] * int(SR * d)
def mix(*tracks):
    n = max(len(t) for t in tracks); return [sum(t[i] if i < len(t) else 0 for t in tracks) for i in range(n)]
def at(track, offset): return silence(offset) + track
def save(name, x):
    peak = max(1e-9, max(abs(v) for v in x)); g = min(1.0, 0.85 / peak)
    fade = int(SR * 0.004); x = [v * g * (min(1, (len(x) - i) / fade)) for i, v in enumerate(x)]
    with wave.open(str(OUT / name), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v)) * 32767)) for v in x))

OUT.mkdir(parents=True, exist_ok=True)
C5, E5, G5, A5, C6, E6, G6, C7 = 523.25, 659.25, 783.99, 880.0, 1046.5, 1318.5, 1568.0, 2093.0
save('tap.wav', tone(2200, 0.03, 0.35, decay=0.008, harm=(1.0,)))
save('check.wav', mix(tone(C6, 0.09, 0.45, decay=0.05), at(tone(G6, 0.16, 0.4, decay=0.08), 0.06)))
save('tick.wav', tone(1320, 0.07, 0.35, decay=0.03, harm=(1.0, 0.1)))
save('rest_end.wav', mix(tone(A5, 0.14, 0.4, decay=0.09), at(tone(C6 * 1.059, 0.14, 0.4, decay=0.09), 0.13), at(tone(E6, 0.32, 0.42, decay=0.16), 0.26)))
save('pr.wav', mix(*[at(tone(f, 0.5, 0.33, decay=0.22, harm=(1.0, 0.3, 0.12, 0.05)), i * 0.085) for i, f in enumerate([C6, E6, G6, C7])]))
save('start.wav', mix(tone(G5, 0.12, 0.42, decay=0.07), at(tone(C6, 0.28, 0.42, decay=0.14), 0.1)))
def swell(f, dur, amp):
    n = int(SR * dur); return [amp * math.sin(math.pi * i / n) ** 2 * (math.sin(2 * math.pi * f * i / SR) + 0.15 * math.sin(4 * math.pi * f * i / SR)) for i in range(n)]
save('finish.wav', mix(swell(C5, 1.0, 0.3), swell(G5, 1.0, 0.25), at(swell(E6, 0.85, 0.18), 0.12)))
print(sorted(p.name for p in OUT.iterdir()))
