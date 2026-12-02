"""Rebuild the game's original attack sounds, including firearm and elemental effects."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'audio' / 'attacks'
OUT.mkdir(parents=True, exist_ok=True)

SPECS = {
    'soldier_1': ('rifle', .30, 112),
    'soldier_2': ('rifle', .34, 92),
    'soldier_3': ('rifle', .38, 74),
    'gangster_1': ('pistol', .25, 175),
    'gangster_3': ('pistol', .29, 145),
    'fire_wizard': ('fire', .42, 330),
    'lightning_mage': ('lightning', .37, 790),
    'wanderer': ('arcane', .46, 260),
    'kitsune': ('blue_fire', .42, 505),
    'samurai_archer': ('bow', .28, 270),
    'knight': ('metal', .30, 155),
    'samurai': ('slash', .25, 350),
    'brawler': ('punch', .20, 105),
}

def envelope(t, duration, attack=.003, power=2.0):
    return min(1.0, t / attack) * max(0.0, 1.0 - t / duration) ** power

for seed, (name, (style, duration, pitch)) in enumerate(SPECS.items(), 1):
    rng = random.Random(seed * 9173)
    phase = 0.0
    filtered = 0.0
    samples = []
    echo = [0.0] * int(RATE * .07)
    for i in range(int(duration * RATE)):
        t = i / RATE
        u = t / duration
        white = rng.uniform(-1.0, 1.0)
        filtered = .86 * filtered + .14 * white
        frequency = pitch * (1.7 - 1.15 * u)
        if style in ('fire', 'blue_fire', 'arcane'):
            frequency = pitch * (.7 + .75 * u)
        phase += 2.0 * math.pi * frequency / RATE
        tone = math.sin(phase)
        output = 0.0
        if style in ('rifle', 'pistol'):
            # Fast muzzle crack, a low explosive body and a short outdoor tail.
            crack = white * math.exp(-t / (.003 if style == 'rifle' else .002))
            thump = (filtered * .8 + math.sin(phase * .44) * .2) * math.exp(-t / (.040 if style == 'rifle' else .027))
            tail = filtered * math.exp(-t / (.12 if style == 'rifle' else .085))
            output = .64 * crack + .82 * thump + .17 * tail
            if style == 'rifle':
                output += .24 * white * math.exp(-((t - .018) / .005) ** 2)
            delayed = echo[i % len(echo)]
            echo[i % len(echo)] = output
            if i >= len(echo):
                output += .13 * delayed
        elif style in ('fire', 'blue_fire'):
            flicker = .5 + .5 * math.sin(t * (143 if style == 'fire' else 109) + math.sin(t * 67))
            crackle = white if rng.random() < (.018 if style == 'fire' else .010) else 0.0
            whoosh = .58 * filtered + .28 * tone + .20 * math.sin(phase * 1.52)
            output = (whoosh * flicker + .5 * crackle) * envelope(t, duration, .035, 1.1)
        elif style == 'lightning':
            arc = 1.0 if int(t * 113) % 7 < 3 else .18
            spark = white * math.exp(-t / .004)
            output = (.75 * white + .26 * math.sin(phase * 1.77)) * arc * envelope(t, duration, .002, 1.55) + .38 * spark
        elif style == 'arcane':
            chord = .52 * tone + .25 * math.sin(phase * 1.5) + .20 * math.sin(phase * 2.01)
            output = (chord + .12 * filtered) * envelope(t, duration, .02, 1.3)
        elif style == 'bow':
            twang = math.sin(phase * (1.0 + u * .9))
            output = (.67 * twang + .30 * filtered) * envelope(t, duration, .002, 2.1)
        elif style == 'metal':
            output = (.30 * white + .40 * math.sin(phase * 2.31) + .25 * math.sin(phase * 3.82)) * envelope(t, duration, .002, 2.0)
        elif style == 'slash':
            output = (.8 * filtered + .18 * tone) * envelope(t, duration, .035, 1.5)
        else:
            output = (.65 * filtered + .33 * math.sin(phase * .5)) * envelope(t, duration, .003, 2.4)
        output = math.tanh(output * (.95 if style in ('rifle', 'pistol') else .65)) * .68
        samples.append(struct.pack('<h', int(max(-1.0, min(1.0, output)) * 32767)))
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as sound:
        sound.setnchannels(1)
        sound.setsampwidth(2)
        sound.setframerate(RATE)
        sound.writeframes(b''.join(samples))
    print(name, duration)

