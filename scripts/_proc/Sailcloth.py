"""A17's four sewn panels: madder, sun-bleached paint and a transmission mask."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates


def bake():
    rng = np.random.default_rng(1717)
    h, w = 1024, 2048
    v, u = np.indices((h, w), dtype=np.float32) + .5
    u /= w
    v /= h

    def noise(x, y):
        samples = rng.standard_normal((y, x), dtype=np.float32)
        return map_coordinates(samples, (v * y, u * x), order=3, mode='reflect')

    def edge(distance, width, softness):
        return np.clip((width - np.abs(distance)) / softness + .5, 0., 1.)

    # Broad strips towards the foot of each fan; narrow bias tapes at the horn.
    gore = np.floor(v * 4)
    local = v * 4 - gore
    billow = np.sin(np.pi * local)
    fold = noise(29, 13)
    pin = noise(163, 22)
    warp = noise(708, 35)
    weft = noise(53, 374)
    tooth = rng.standard_normal((h, w), dtype=np.float32)
    s = u * (11.8 - 1.95 * gore) - local * (.32 + u * 1.08) + .052 * billow
    s += .008 * fold + .003 * tooth
    dx = s - np.round(s)
    dy = np.minimum(local, 1. - local)
    panel = np.cos(3.14159 * np.floor(s))
    hem = edge(1. - u, .038, .003)
    double = np.maximum(edge(dy, .091, .012), hem)
    lap = edge(dx, .051, .012)
    seam = np.maximum(edge(dy - .091, .011, .006), edge(dx + .044, .014, .008))
    cross = local - .42 - .087 * np.sin(u * 4.5 + gore) + .005 * pin
    tape = edge(cross, .031, .008) * np.clip((u - .14) * 9., 0., 1.)
    # Two interrupted rows of pale saddle stitch across each batten pocket.
    stitch = edge(dy - .079, .004, .004) * edge((u * 136) % 1 - .5, .31, .1)
    stitch += edge(dx - .048, .007, .006) * edge((v * 128) % 1 - .5, .28, .1)
    # Brass cringles, ringed with a second layer of cloth along the scallop.
    hole = np.hypot((u - .974) * 1.83, (local - .125) % .25 - .125)
    ring = edge(hole - .012, .0027, .002)
    double = np.maximum(double, edge(hole, .027, .006))
    mottle = noise(260, 114)
    cloud = .47 * noise(9, 5) + .32 * fold + .38 * noise(88, 49) + .36 * mottle
    wear = np.clip((.23 * pin + .23 * warp + .27 * weft + .28 * tooth + .75 * mottle - 1.17) * 1.9, 0., 1.)
    faded = np.clip(.44 + .181 * cloud + .039 * pin + .066 * panel + .28 * wear, 0., 1.)
    band = edge(v - .421 + .029 * u + .001 * pin + .001 * tooth, .034, .003)
    band *= np.clip((u - .092) * 15., 0., 1.) * (1. - .83 * wear)
    linen = .051 * warp + .057 * weft + .066 * tooth + .035 * pin
    weave = .16 * tape + .19 * double + .213 * lap + .38 * seam + .65 * edge(hole, .009, .003)
    depth = np.clip(1. + linen - weave, .23, 1.22)
    transmission = (.59 + .25 * cloud + .26 * wear + .05 * pin + linen) * depth
    transmission *= (1. - .73 * double) * (1. - .48 * lap) * (1. - .38 * band)
    channels = []
    for dark, faded_red, chalk, brass in [(125, 205, 246, 218), (32, 81, 228, 159), (24, 48, 195, 94)]:
        dye = dark + (faded_red - dark) * faded
        paint = chalk * (.97 + .09 * cloud)
        base = ((1. - band) * dye + band * paint) * depth + 62. * stitch
        channels.append(base * (1. - ring) + ring * brass)
    pixels = np.stack([*channels, 255. * transmission], axis=-1)
    target = Path(__file__).resolve().parents[2] / 'assets/Textures/Tideforge/Sailcloth.png'
    Image.fromarray(np.clip(pixels, 0, 255).astype('uint8')).save(target)


if __name__ == '__main__':
    bake()
