"""Generate seamless relief maps for the Compatibility renderer.

Run with Python, numpy, Pillow and scipy. Each tile has a 16 px wrapping
gutter. RG stores signed surface slopes, B diffuse value, A material mask.
All patterns are original and synthesized in linear data space.
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree

OUT = Path(__file__).resolve().parents[1]/'game/art'
N = 992
Y, X = np.indices((N, N), dtype='f')
rng = np.random.default_rng(19881217)


def saturate(a):
    return np.clip(a, 0., 1.)


def ease(a, b, x):
    t = saturate((x-a)/(b-a))
    return t*t*(3.-2.*t)


def blur(a, sigma):
    return nd.gaussian_filter(a, sigma, mode='wrap', truncate=3.)


def noise(scale=1., stretch=1.):
    """Band-limited tileable noise with a unit standard deviation."""
    if scale <= 0:
        return rng.standard_normal(X.shape, dtype='f')
    n = max(3, round(N/scale))
    m = max(3, round(N/(scale*stretch)))
    source = rng.standard_normal((m, n), dtype='f')
    data = nd.map_coordinates(source, [Y*(m/N), X*(n/N)], order=3, mode='grid-wrap')
    return (data-data.mean())/data.std()


def spectrum(frequencies):
    return sum(noise(scale)*weight for scale, weight in frequencies)


def cells(count, distortion, aspect=1.):
    # Distances to two nearby seeds give a continuous, warped cell boundary.
    sites = rng.random((count, 2))*(N, N*aspect)
    tree = cKDTree(sites, boxsize=[N, N*aspect])
    xy = np.stack(((X+distortion*noise(17)) % N,
                   (Y+distortion*noise(23)) % N*aspect), axis=-1)
    dist, ix = tree.query(xy, k=2, workers=4)
    variation = rng.standard_normal(count, dtype='f')[ix[:, :, 0]]
    return dist[:, :, 0].astype('f'), np.diff(dist, axis=2)[:, :, 0].astype('f'), variation


def strands(count, length, width, angle=None, curl=False):
    tile = Image.new("L", (N, N))
    draw = ImageDraw.Draw(tile)
    for _ in range(count):
        x, y = rng.uniform(0, N, 2)
        theta = rng.uniform(0, math.tau) if angle is None else angle+rng.normal()*.23
        steps = 9 if curl else 2
        span = length*rng.uniform(.36, 1.55)/steps
        delta = rng.uniform(.26, .86)*rng.choice([-1, 1]) if curl else .16
        points = [(x, y)]
        for _ in range(steps):
            x += span*math.cos(theta)
            y += span*math.sin(theta)
            theta += delta+.11*rng.normal()
            points.append((x, y))
        line_width = int(rng.integers(1, width+1))
        value = int(rng.integers(38, 255))
        reach = length*1.6
        dx = [0]+([N] if x < reach else [-N] if x > N-reach else [])
        dy = [0]+([N] if y < reach else [-N] if y > N-reach else [])
        for i in dx:
            for j in dy:
                draw.line([(a+i, b+j) for a, b in points], fill=value, width=line_width)
    return np.asarray(tile, dtype='f')/255.


def material(height, value, mask):
    h = blur(height.astype('f'), .56)
    def slope(axis):
        return .5+.25*(np.roll(h, 1, axis)-np.roll(h, -1, axis))
    maps = np.stack((slope(1), slope(0), value, mask), axis=2)
    return np.pad(np.round(saturate(maps)*255).astype('u1'), ((16,16),(16,16),(0,0)), mode='wrap')


def broadcloth():
    # A two-over-two twill. Broken fibres cross the yarns at a shallow angle.
    warp = (X+.15*noise(6)+.64*noise(38))*(math.tau/4.)
    weft = (Y+.16*noise(8)+.94*noise(36))*(math.tau/4.)
    front = .5+.5*np.cos((warp+weft)/4.)
    twill = np.cos(warp)*front+np.cos(weft)*(1.-front)
    yarn = noise(2., 4.)*.52 + noise(3., .29)*.48
    fuzz = blur(strands(18100, 13., 2, -.8), .45)
    pile = noise(23.)*.45+noise(4.)*.55
    return material(.33*twill+.24*yarn+.43*fuzz+.09*pile,
                    .466+.079*twill+.043*pile+.053*noise(0)+.225*fuzz,
                    .57+.12*yarn+.23*fuzz-.1*twill)


def shearling():
    rolls = blur(strands(18300, 38., 5, curl=True), .83)
    loose = blur(strands(29300, 31., 2, curl=True), .53)
    roots = noise(11.)+.53*noise(4.)
    clumps = ease(-1.65, 1.45, roots)
    return material(2.4*clumps+1.91*rolls+1.27*loose,
                    .208+.20*clumps+.37*rolls+.32*loose+.062*noise(0),
                    .21+.57*clumps+.19*loose)


def leather():
    _, edge, pebble = cells(13470, 1.78, .81)
    grain = ease(0., 3., edge+.49*noise(1.7))
    crevice = ease(.82, 2., noise(9, 3.2)+.18*noise(3))
    wear = noise(45)*.55+noise(16)*.36
    return material(.78*grain+.15*pebble-.62*crevice+.24*noise(3),
                    .42+.13*grain+.036*pebble+.034*wear+.031*noise(0),
                    .44+.14*grain+.103*wear+.22*crevice)


def timber():
    rings=(X+12.*noise(82.,2.8)+2.1*noise(30.,4.)+.36*noise(4))*math.tau/16.
    tight=.61*np.sin(rings)+.39*np.sin(2.*rings+.34)
    fibre=noise(1.5, 23.)
    knot=ease(.83, 2., noise(18, 2.4))
    return material(.34*tight+.28*fibre-.91*knot,
                    .52+.08*tight+.069*fibre-.21*knot+.045*noise(12),
                    .61+.13*noise(31)+.17*tight)


def roadway():
    # Coarse stones, pitch voids and intermittent frost-heaved cracks.
    dist, edge, seed = cells(16270, 1.25)
    pebbles = ease(.3, 3., edge)*ease(-.97,.58, seed)
    _, line, _ = cells(29, 6.)
    line += noise(2)*1.5+noise(6)*2.1
    crack = (1.-ease(.35, 3.3, abs(line)))*ease(-.12,1.,noise(154))
    ruts = spectrum([(114,.52),(28,.33),(9,.24)])
    grit = noise(1.8)
    pits = ease(.91,2.,grit+.29*noise(4.5))
    h = ruts*2.7+.65*pebbles+.44*grit-.38*pits-2.*crack
    value = .437+.18*pebbles+.079*grit-.108*pits-.26*crack+.057*ruts
    return material(h,value,.52+.13*ruts+.14*pebbles-.22*crack)


def powder():
    wind = noise(37, 2.6)
    grit = noise(1.62)
    lumps = spectrum([(87,.52),(24,.50),(6,.32),(3,.19)])
    clods = ease(.32,1.66,lumps+.18*grit)
    slush = ease(.1,2.1,wind+lumps)
    return material(4.*lumps+2.9*clods+.65*grit+wind*3.1,
                    .497+.068*lumps+.065*grit+.14*clods-.16*slush,
                    .35+.16*wind+.19*clods+.26*slush)


def plaster():
    scale = spectrum([(113,.68),(36,.53),(13,.37),(3,.28)])
    aggregate = noise(1.54)
    pores = ease(.78,1.61,aggregate+.28*noise(7))
    _, fissures, _ = cells(18, 6.7)
    fissures = (1.-ease(.44,2.6,abs(fissures+noise(2.3)*1.26)))*ease(.31,1.,scale)
    stain = ease(-.4,1.74,noise(7, 16.)*.72+scale*.65)
    h = .95*scale+.32*aggregate-.95*pores-1.6*fissures
    return material(h,.59+.079*scale-.16*pores-.19*stain-.31*fissures,.16+.71*stain+.09*aggregate)


def enamel():
    pits = spectrum([(82,.36),(21,.49),(6,.48),(2,.27),(0,.14)])
    chip = ease(.98,1.4,pits)
    rust = ease(.55,1.26,pits)+.05*noise(0)
    scratches = strands(1190,42.,1,.29)
    return material(-1.6*chip-.52*scratches+.087*noise(2.4),
                    .54+.054*pits-.22*chip-.19*scratches+.044*noise(1.3),
                    .07+.83*rust+.33*scratches)


if __name__ == "__main__":
    for name, tiles in [('tailoring', [broadcloth, shearling, leather, timber]),
                        ('relief', [roadway, powder, plaster, enamel])]:
        a, b, c, d = (f() for f in tiles)
        pixels = np.vstack((np.hstack((a,b)), np.hstack((c,d))))
        Image.fromarray(pixels).save(OUT/(name+'.png'), compress_level=8)
        print(name, pixels.shape, flush=True)
