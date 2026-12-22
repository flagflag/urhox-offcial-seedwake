"""Bake the 守灯 folios from our local production archive (Pillow, numpy, scipy).
Only the finished plates in assets are needed to run the game.
"""
from math import pi, cos, sin

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps
from scipy.ndimage import gaussian_filter

from fieldplates import OUT, ROOT, noise, rand

ART = ROOT/'docs/design/Seedwake'
W, H = SIZE = 1792, 1008
Y, X = np.indices((H, W), dtype='f') / np.array([H, W], dtype='f')[:, None, None]
INK = np.array([7, 12, 16], dtype='f')
GOLD = np.array([249, 197, 111], dtype='f')


def ramp(x, a, b):
    k = np.clip((x-a)/(b-a), 0, 1)
    return k*k*(3-2*k)


def mix(a, b, t):
    return a + (b-a)*t[..., None]


def pixels(a):
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'))


def scene(version, number):
    source, = (ART/version/'Originals').glob(f'*场景*/{number:02d} *.png')
    return source


def leaf(mask, name):
    # Light the raised edges of the foil. Scratches cross letter boundaries.
    w, h = mask.size
    alpha = np.array(mask, dtype='f')/255
    y, x = np.mgrid[:h, :w]
    grain = noise(mask.size, 1)*.049 + noise(mask.size, 5)*.059 + noise(mask.size, 37)*.072
    bevel = gaussian_filter(alpha, 1.5, order=(1, 0))
    t = .79 + .18*np.cos(7*x/w+4*y/h) + grain + 1.6*bevel
    color = mix(np.array([97, 54, 21]), np.array([255, 232, 176]), t)
    color += np.maximum(0, t-.8)[..., None]*150
    pixels(np.dstack((color, alpha*255))).save(OUT/(name+'.png'))


def instruments():
    mask = Image.new('L', (1600, 360))
    draw = ImageDraw.Draw(mask)
    font = ImageFont.truetype(str(ROOT/'assets/Fonts/SeedwakeSerif.ttf'), 326)
    for i, ch in enumerate('守灯'):
        draw.text((600+400*i, 156), ch, anchor='mm', font=font, fill=255)
    leaf(mask, 'WakeTitle')

    # Sails on the pilot's cloak meet in a beacon over the split tide.
    dial = Image.new('L', (480, 480))
    d = ImageDraw.Draw(dial)
    for r, width, gap in [(185, 3, 7), (173, 5, 18), (137, 2, 36)]:
        for a in (0, 180):
            d.arc((240-r, 240-r, 240+r, 240+r), a+gap, a+180-gap, 242, width)
    for j in range(80):
        a = 2*pi*j/80
        r = 234 if j%20 == 0 else 198 if j%5 == 0 else 169
        d.line([(240+cos(a)*k, 240+sin(a)*k) for k in (155, r)], 217, 4 if j%5 == 0 else 2)
    for s in (-1, 1):
        for step in (0, 1, 2):
            inner, outer = [], []
            for u in np.linspace(0, 1, 65):
                x = 240+s*(8+(157-step*31)*u)
                y = 278+step*39-(134-step*43)*u**1.75
                outer.append((x, y))
                inner.append((x, y+32*(1-u**2)))
            d.polygon(outer+inner[::-1], 255)
        d.polygon([(240+s*8, 258), (240+s*68, 148), (240+s*35, 208)], 254)
    d.polygon([(240, 13), (248, 142), (240, 207), (232, 142)], 255)
    d.polygon([(240, 255), (252, 333), (240, 466), (228, 333)], 255)
    for r, c in ((41, 255), (34, 0), (21, 255)):
        d.ellipse((240-r, 191-r, 240+r, 191+r), c)
    leaf(dial.resize((192, 192), Image.Resampling.LANCZOS), 'Windrose')

    mask = Image.new('L', (900, 200))
    d = ImageDraw.Draw(mask)
    for _ in range(950):
        y = rand.uniform(28, 172)
        start = rand.uniform(18, 105)+(100-y)*.36
        end = 808+rand.gauss(0, 34)+(100-y)*.37
        d.line([(start, y+6), ((start+end)/2, y-2), (end, y-5+rand.gauss(0, 3))],
               rand.randint(160, 255), rand.randint(1, 4))
    leaf(mask, 'LeafStroke')

    size = 1024, 430
    y, x = np.indices(size[::-1], dtype='f')
    v = y/430 + .068*x/1024
    dist = x/1024 + .047*noise(size, 27)+.025*noise(size, 6)+.012*noise(size, 1)
    edge = .72-.20*v+.095*np.sin(4*v)+.049*noise((3, 430), 3)[:, :1]
    a = ramp(dist, edge+.29, edge-.35)*ramp(v, 1.02, .63)
    a += .48*ramp(v+.02*noise(size, 3), .98, .27)*ramp(x/1024, .99, .14)
    a *= ramp(x/1024, 1., .89)
    paint = INK + (noise(size, 1)*2+noise(size, 10)*1.7)[..., None]
    pixels(np.dstack((paint, np.clip(a, 0, 1)*202))).save(OUT/'Charcoal.png')


def light_flower(i):
    # Recover transmitted light from pigment density, then rake the exposed veins.
    plate = Image.open(OUT/f'Plate{i}.png').resize((690, 798), Image.Resampling.LANCZOS)
    raw = np.asarray(plate, dtype='f')/255
    a = raw[:, :, 3]
    body = ramp(gaussian_filter(a, 9), .016, .28)
    color = 1-(1-raw[:, :, :3])*a[..., None]
    y, x = np.indices(a.shape, dtype='f')
    light = .63 + .45*ramp(x+.36*y, 860, 43) + .24*np.sin(x/137+y/189)
    rim = np.maximum(0, gaussian_filter(a, 3, order=(1, 0)))
    shade = np.clip(7*gaussian_filter(a, 5, order=(0, 1)), -.32, .25)
    color = color**1.23 * (light+shade)[..., None]*235
    color += np.clip(5*rim, 0, .81)[..., None]*np.array([255, 209, 151])
    alpha = ramp(a+.13*gaussian_filter(a, 2), .017, .29)*(.4+.6*body)
    alpha[690:] = a[690:]*1.6
    return pixels(np.dstack((color, alpha*255)))


def develop():
    cloud = noise(SIZE, 193)*.65 + noise(SIZE, 53)*.36 + noise(SIZE, 16)*.13
    fibre = noise(SIZE, 1)*2.4 + noise(SIZE, 4)*1.1 + noise(SIZE, 17)*1.6
    vellum = INK + np.maximum(-.3, cloud+.49)[..., None]*np.array([6, 8, 9], dtype='f')
    # A slanted cut through the emulsion keeps faces clear of the type.
    stroke = np.interp((Y+X*.71+cloud*.015)%1, np.arange(H)/H, noise((3, H), 3)[:, 0])
    edge = X+.12*(Y-.5) + .037*cloud + .016*stroke + .003*fibre
    borders = ramp(Y, .011, .25)*ramp(Y, 1., .73)
    t = np.hypot((X-.769)*W, (Y-.46)*H)
    grit = noise(SIZE, 1)*.51 + noise(SIZE, 11)*.39 + noise(SIZE, 81)*.66
    ring = np.zeros_like(t)
    for r, width, amount in [(443, 1.2, .68), (453, .7, .5), (453, 7, .28), (483, 1, .39)]:
        ring += ramp(abs(t-r+width*cloud), width*1.7, .1)*amount
    ring *= ramp(grit, -.65, 1.7)*ramp(X, .83, .38)
    for y in range(2):
        curl = Y-.77+.58*(X-.495)**2-.13*np.sin(5.27*X+y*.5)+.019*cloud
        ring += ramp(abs(curl), .014, .0001)*ramp(grit, .79, 2.4)*ramp(X, .95, .36)*.85

    def save(plate, name, seam):
        title = name=='Lamplight'
        reveal = ramp(edge, seam-.12, seam+.12)*.63+ramp(edge, seam-.25, seam+.09)*.37
        fog = ramp(X, seam-.24, seam-.064)*ramp(X, .997, .88)
        image = mix(vellum, plate, ramp(edge, .145, .56) if title else reveal*fog)
        gilt = ring + ramp(grit, 1.46, 3)*ramp(abs(edge-seam), .084, 0)*.82
        image = mix(image, GOLD, np.clip(gilt, 0, 1))
        image = mix(INK, image, ramp(Y, 1.18, .67) if title else .25+.75*borders)
        image += fibre[..., None]*(.31+.57*borders[..., None])
        pixels(image).save(OUT/f'{name}.jpg', quality=93, subsampling=0, optimize=True)

    final = ART/'V25/Final'
    scenes = [
        ('Lamplight', scene('V11', 1), .233, .008, 1.04, .37),
        ('Watch1', final/'Nut-B.png', .35, .05, .714, .46),
        ('Watch2', final/'N09-A.png', .347, .08, .66, .45),
        ('Watch3', final/'K01-A.png', .36, .069, .69, .46),
        ('Memory1', scene('V10', 4), .389, .113, .702, .45),
        ('Memory2', scene('V11', 3), .31, .064, .802, .456),
        ('Memory3', scene('V8', 2), .41, .096, .711, .46),
        ('Gale', ART/'V23/Final/A17-B.png', .238, -.011, .789, .681),
    ]
    for name, path, left, top, width, seam in scenes:
        original = Image.open(path).convert('RGB')
        size = round(W*width), round(W*width*original.height/original.width)
        picture = original.resize(size, Image.Resampling.LANCZOS)
        film = Image.new('RGB', SIZE)
        film.paste(picture, (round(left*W), round(top*H)))
        soft = ramp(X, left, left+.09)*ramp(Y, top, top+.14)*ramp(Y, top+size[1]/H, top+size[1]/H-.17)
        color = (np.asarray(film, dtype='f')-83)*1.055+83
        color[:, :, 2] += 8*ramp(color[:, :, 0], 165, 21)
        save(mix(vellum, color, soft), name, seam)

    # The two small instrument headers share one texture, independent of page turns.
    headers = Image.new('RGB', (808, 572))
    for row, source in enumerate((scene('V11', 1), scene('V11', 7))):
        view = ImageOps.fit(Image.open(source).convert('RGB'), (808, 286), centering=(.5, .34))
        headers.paste(view, (0, 286*row))
    headers.save(OUT/'Frontispiece.jpg', quality=92)

    arch = ImageOps.fit(Image.open(scene('V11', 7)).convert('L'), SIZE)
    r = np.hypot((X-.693)*1.64, Y-.43)
    light = np.exp(-r*r*4.9)*(.45+.5*np.asarray(arch, dtype='f')/255+.09*cloud)
    pool = INK+light[..., None]*np.array([31, 79, 89], dtype='f')
    y, x = np.indices(Y.shape)
    under = np.clip(1552-y+cloud*9+np.sin(y*.49)*7, 0, H-1).astype(int)
    below = pool[under,x]*.57+noise((1, H), 1)[..., None]*5
    pool = mix(pool, below, ramp(Y, .757, .79))
    strip = Image.new('RGBA', (640, 128))
    for i in range(1, 6):
        flower = light_flower(i)
        thumb = flower.crop((0, 0, 690, 690)).resize((128, 128), Image.Resampling.LANCZOS)
        strip.paste(thumb, (128*(i-1), 0))
        canvas = pixels(pool)
        display = flower.resize((628, 726), Image.Resampling.LANCZOS)
        canvas.paste(display, (926, 167), display)
        save(np.asarray(canvas, dtype='f'), f'Study{i}', .376)
    strip.save(OUT/'Specimens.png')


if __name__ == '__main__':
    if not ART.is_dir():
        raise SystemExit('Rebaking needs the local docs/design/Seedwake archive. The game includes the finished art.')
    instruments()
    develop()
