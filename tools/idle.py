"""Loop a slow four-cylinder idle, including firing variation and fan noise."""
import math
import random
import array
import wave
from pathlib import Path

rate = 24000
seconds = 12
count = rate * seconds
tau = math.tau
rng = random.Random(22031)
# A full four-stroke cycle every two revolutions, 720 rpm nominal.
cycles = 72
fires = [amp * rng.uniform(.86, 1.1) for _ in range(cycles)
         for amp in (1., .92, .97, .87)]
air = [rng.uniform(-1, 1) for _ in range(count)]
data = []
lo = hi = valve = 0.
# Warm the filters using the end of the same periodic signal.
for i in range(-rate, count):
    u = (i % count) / count
    t = u * tau
    crank = 4*cycles*u + .72*math.sin(3*t) + .21*math.sin(8*t) + .044*math.sin(19*t)
    fire = math.floor(crank)
    phase = crank-fire
    strength = fires[fire % len(fires)]
    pulse = tau*phase
    # Combustion and exhaust pulses excite the block and the silencer.
    base = (.26*math.sin(pulse) + .49*math.sin(pulse*2+.21)
            + .35*math.sin(pulse*3-.8) + .16*math.sin(pulse*5))
    thud = math.sin(pulse*4.44-.23)*math.exp(-phase*5.7)
    thud += .21*math.sin(pulse*9.15)*math.exp(-phase*6)
    lo += .044*(air[i]-lo)
    hi += .24*(air[i]-hi)
    valve += .52*(air[i]-valve)
    mechanical = (hi-lo)*(.14+.34*math.exp(-phase*7))
    mechanical += (valve-hi)*.47*math.exp(-((phase-.37)*28)**2)
    fan = .019*math.sin(crank*tau*6.5+.32*math.sin(7*t))
    x = .58*base*strength + .58*thud*strength + mechanical + fan + .55*lo
    if i>=0:
        data.append(math.tanh(x*1.25))
with wave.open(str(Path(__file__).resolve().parents[1]/'game/art/idle.wav'),'wb') as out:
    out.setparams((1,2,rate,0,'NONE','not compressed'))
    out.writeframes(array.array('h',(round(29000*x) for x in data)).tobytes())
