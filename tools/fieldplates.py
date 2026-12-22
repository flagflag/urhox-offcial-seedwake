"""Offline print plates for the 守灯 field journal. Pillow, numpy and fonttools."""
from math import cos, sin, pi, sqrt
from pathlib import Path
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/Textures/Herbarium'
OUT.mkdir(exist_ok=True, parents=True)
rand = random.Random(39018)
u = rand.uniform
gold = (234, 192, 117)
ink = (5, 25, 31)


def mix(a, b, t):
    return tuple(round(v+(w-v)*t) for v, w in zip(a, b))


def noise(size, scale):
    rng = np.random.default_rng(rand.randrange(1000000))
    samples = rng.normal(size=(size[1]//scale, size[0]//scale)).astype('f')
    return np.asarray(Image.fromarray(samples).resize(size, Image.Resampling.BICUBIC))


def grain(image):
    a = np.asarray(image).copy()
    n = 5*noise(image.size, 1)+3*noise(image.size, 3)+4*noise(image.size, 47)
    a[:, :, :3] = np.clip(a[:, :, :3]+n[:, :, None], 0, 255)
    return Image.fromarray(a)


def blade(d, base, tip, width, bend, color, vein, ridges=6):
    # Curved lance with a fold and fine parallel ribs.
    x, y = base
    dx, dy = tip[0]-x, tip[1]-y
    norm = max(1, sqrt(dx*dx+dy*dy))

    def point(k, r):
        t = k/24
        offset = (bend*4*t*(1-t)+width*r*sin(pi*t)**.72)/norm
        return (x+dx*t-dy*offset, y+dy*t+dx*offset)

    def rib(r):
        return [point(k, r) for k in range(25)]
    d.polygon(rib(-1)+rib(1)[::-1], color)
    d.polygon(rib(0)+rib(1)[::-1], mix(color, ink, .32))
    for j in range(-ridges, ridges+1):
        d.line(rib(j/ridges), vein if j in (-ridges, 0) else mix(color, vein, u(.08, .27)), 1)


def coast():
    w, h = size = 2560, 1440
    cx, cy, horizon = 1790, 623, 923
    y, x = np.ogrid[:h, :w]
    r = np.hypot(x-cx, y-cy)
    cloud = sum(noise(size, s)*a for s, a in [(5, .005), (19, .014), (66, .04), (208, .09)])
    sky = np.clip(1-r/1280+cloud, 0, 1)
    a = np.stack([np.interp(sky, [0, .44, .69, .87, 1], channel) for channel in
                  zip(ink, (15, 64, 69), (54, 124, 120), (193, 191, 146), (250, 207, 143))], axis=2)
    a[r<259] = np.array((255, 215, 147))+np.broadcast_to((cy-y)*.11, size[::-1])[r<259, None]
    canvas = Image.fromarray(a.clip(0, 255).astype('uint8'))
    d = ImageDraw.Draw(canvas)
    for radius in [272, 278, 415, 571, 577]:
        d.ellipse((cx-radius, cy-radius, cx+radius, cy+radius), outline=mix((30, 74, 74), gold, .63))
    for i in range(360):
        t = i*pi/180
        l = 555 if i%15==0 else 564 if i%5==0 else 568
        d.line((cx+l*cos(t), cy+l*sin(t), cx+572*cos(t), cy+572*sin(t)), gold)
    for i in range(670):
        px, py = u(810, w), u(12, 850)
        if (px-cx)**2+(py-cy)**2>270**2:
            b = u(.3, 1.9)
            d.ellipse((px-b, py-b, px+b, py+b), mix((30, 74, 74), gold, u(.15, .95)))
    for i in range(43):
        px, py = u(950, w), u(353, 810)
        d.line((px, py, px+u(51, 336), py), (235, 210, 153))
    for level, color in enumerate([(113, 158, 139), (61, 119, 116), (26, 78, 81), (12, 52, 60)]):
        heights = np.zeros(w)
        for n in (5, 16, 32, 100, 276, 1700):
            heights += np.interp(np.arange(w), np.linspace(0, w, n), [u(-1, 1) for _ in range(n)])*427/n**.67
        for i, dy in enumerate(heights):
            drop = max(0, abs(i-cx)-130)*.52
            top = int(729+66*level+dy-drop)
            d.line((i, top, i, horizon), color)
            if rand.random()<.15:
                d.line((i, top, i, top-u(1, 20)), color, 3)
            if i%6==0:
                d.line((i, top+3, i, top+u(6, 70)), mix(color, gold, .14))
    # The greenhouse is open to the sky. Interrupted arcs, corroded segments and vines.
    for radius in (398, 384, 328, 303, 259):
        for i in range(72):
            t = pi+i*pi/72
            if 22<i<33 and radius>335 or 45<i<50 and radius<320 or u(0, 1)<.08:
                continue
            y0 = horizon+30
            box = (cx-radius, y0-radius, cx+radius, y0+radius)
            d.arc(box, 180+i*2.5, 183+i*2.5, ink, 12 if radius>330 else 7)
            d.arc(box, 180+i*2.5, 182.3+i*2.5, gold, 2)
            px, py = cx+radius*cos(t), y0+radius*sin(t)
            if i%4==0:
                d.line((px, py, px-26*cos(t), py-26*sin(t)), ink, 8)
            for _ in range(rand.randrange(6)):
                length = 77*u(0, 1)**3
                q = px+u(-5, 5)
                d.line((q, py+3, q, py+length), (17, 58, 62), 2)
                for k in range(int(length/4)):
                    b = q+u(-3, 3)
                    d.ellipse((b, py+k*4+3, b+4, py+k*4+7), (23, 67, 65))
    for i in range(39):
        px = cx+u(-306, 306)
        top = horizon-u(36, 124)-132*np.exp(-((px-cx)/58)**2)
        d.rectangle((px, top, px+u(8, 48), horizon), ink)
        d.line((px+3, top-u(3, 83), px+3, top+5), ink, 2)
        for j in range(8):
            d.line((px+6, top+6*j, px+9, top+6*j), gold)
    for i in range(1330, 2310, 3):
        top = horizon-16-43*sin(.021*i)**2-46*abs(i-cx)/510
        d.rectangle((i, top-u(0, 14), i+6, horizon), ink)
    for i in range(13):
        px, py = u(1320, 1800), u(213, 472)
        z = u(.29, .94)
        d.polygon([(px+a*z, py+b*z) for a, b in [(-26, -8), (-5, -5), (0, 1), (11, -9), (24, -11), (1, 7)]], ink)
    water = np.asarray(canvas).copy()
    for j in range(horizon, h):
        k = j-horizon
        offset = int((5+k*.12)*sin(k*1.54)+u(-6, 6))
        water[j] = np.roll(water[horizon-1-k], offset, 0)*.53+np.array((6, 40, 47))*.47
    canvas = Image.fromarray(water)
    d = ImageDraw.Draw(canvas)
    for _ in range(3900):
        px, py = u(600, w), u(horizon, h)
        light = abs(px-cx)<u(18, 210)
        d.line((px, py, px+u(3, 97), py), mix(ink, gold if light else (61, 128, 125), u(.03, .94)), rand.choice([1, 1, 2, 3]))
    shade = np.maximum(np.clip((1400-x)/600, 0, 1), np.clip((y-1040)/330, 0, 1))[:, :, None]
    canvas = Image.fromarray((np.array(canvas)*(1-shade)+np.array(ink)*shade).astype('uint8'))
    d = ImageDraw.Draw(canvas)
    for side in (-1, 1):
        edge = 0 if side==1 else w
        for j in range(70):
            px = u(-300, 1450 if side==1 else 844)
            length = u(128, 689)*(1-max(0, px)/1850)
            tx = px+u(-.34, .96)*length
            blade(d, (edge+side*px, h+45), (edge+side*tx, h-length), length*u(.035, .123),
                  u(-.23, .23)*length, mix(ink, (29, 101, 98), u(0, .8)), mix(ink, gold, u(.08, .53)))
        for j in range(13):
            px = u(-94, 1046 if side==1 else 590)
            length = (h*.78 if side==-1 else h*.44)*u(.6, 1.13)*(1-px/1750)
            bend = length*u(.07, .44)
            tint = mix((74, 100, 82), gold, u(.22, 1))
            def stalk(t):
                return edge+side*(px+bend*t*t), h+47-length*t
            d.line([stalk(i/100) for i in range(101)], tint, 2)
            for i in range(105):
                t = .62+i*.0036
                a, b = stalk(t)
                s = length*u(.036, .162)*(1.38-t)
                dx = (bend*2/length+u(-.88, .88))*side*s
                d.line((a, b, a+dx*.46, b-.62*s, a+dx, b-s), tint)
                d.line((a, b, a+dx*.35, b-.49*s), tint, 2)
    grain(canvas).save(OUT/'Estuary.jpg', quality=94, subsampling=0)


def plates(path):
    # Transmitted-light studies on white, Mivo 6b203d9d0cc1f3bf1705a198.
    sheet = Image.open(path).convert('RGB')
    assert sheet.size == (4096, 2737)

    def isolate(box, contour=None):
        # Recover optical density, not a binary cutout: the paper should still
        # show through a pale petal, even where the ink is almost colourless.
        scan = sheet.crop(tuple(round(p*n/d) for p,n,d in zip(box, sheet.size*2, (1152,768)*2)))
        if contour:
            mask = Image.new('L', scan.size)
            ImageDraw.Draw(mask).polygon([(x*scan.width,y*scan.height) for x,y in contour], 255)
            scan = Image.composite(scan, Image.new('RGB', scan.size, 'white'), mask)
        pigment = np.maximum(0, 246-np.asarray(scan, dtype='f'))/246
        density = pigment.max(axis=2, keepdims=True)
        alpha = density**.73
        color = 1-pigment/np.maximum(alpha, .001)
        rgba = np.concatenate((color, alpha*np.clip((density-.012)*24, 0, 1)), axis=2)
        image = Image.fromarray((rgba*255).astype('uint8'))
        return image.crop(image.getchannel('A').point(lambda v: 255 if v>52 else 0).getbbox())

    # The final 160 rows hold a compressed, broken reflection below the waterline.
    rng = np.random.default_rng(526)
    for i in range(5):
        x, y = i%3*384, i//3*384
        art = isolate((x,y,x+384,y+384))
        art.thumbnail((1008,1024), Image.Resampling.LANCZOS)
        canvas = Image.new('RGBA', (1024,1184))
        canvas.paste(art, ((1024-art.width)//2,1024-art.height))
        pixels = np.array(canvas)
        for j in range(160):
            t = j/160
            offset = round((3+20*t)*(rng.normal()+sin(.3*j)))
            row = pixels[1023-round(j*6.2)]
            reflected = np.roll(row, offset, axis=0)
            reflected[:, 3] = reflected[:, 3]*rng.uniform(.05,.57)*(1-t)**1.25
            pixels[1024+j] = reflected
        Image.fromarray(pixels).save(OUT/f'Plate{i+1}.png')

    petals = Image.new('RGBA', (5*64, 3*64))
    cuts = [((780,394,932,551), [(0,0),(1,0),(1,.88),(.84,.91),(.74,1),(0,1)]),
            ((995,396,1146,579), [(0,0),(1,0),(1,1),(.25,1),(0,.48)]),
            ((788,581,928,749), [(0,0),(.73,0),(.94,.53),(1,.7),(1,1),(0,1)])]
    for j,(box,contour) in enumerate(cuts):
        petal = isolate(box,contour)
        petal.thumbnail((60,60), Image.Resampling.LANCZOS)
        alpha = petal.getchannel('A').point(lambda v: min(255, v*1.75))
        for i,tint in enumerate([(170,40,69),(219,98,14),(8,77,126),(87,52,131),(178,39,14)]):
            color = Image.new('RGBA', petal.size, tint)
            color.putalpha(alpha)
            petals.paste(color, (i*64+(64-color.width)//2,j*64+(64-color.height)//2))
    petals.save(OUT/'Petals.png')


def index_strip():
    # Keep the five small portraits resident without loading every large plate.
    strip = Image.new('RGBA', (640, 128))
    for i in range(5):
        art = Image.open(OUT/f'Plate{i+1}.png').crop((0,0,1024,1024))
        strip.paste(art.resize((128, 128), Image.Resampling.LANCZOS), (128*i, 0))
    strip.save(OUT/'Posy.png')


def wash():
    # The field notification is a slip cut from the same coastal print.
    paper = Image.open(OUT/'Dusk.jpg').resize((1024,576), Image.Resampling.LANCZOS)
    art = Image.blend(paper.crop((0,0,1024,256)),paper.crop((0,268,1024,524)),.34).convert('RGBA')
    y, x = np.mgrid[-1:1:256j, -1:1:1024j]
    rng = np.random.default_rng(234)
    fiber = np.asarray(Image.fromarray(rng.normal(size=(29,83)).astype('f')).resize(art.size))
    mask = np.clip((1-np.maximum(abs(x)*1.03,abs(y)*1.08)+fiber*.013)*42,0,1)
    art.putalpha(Image.fromarray((mask*251).astype('uint8')))
    art.save(OUT/'Ink.png')


def display_font():
    from fontTools import subset
    from fontTools.varLib.instancer import instantiateVariableFont
    face = subset.load_font('C:/Windows/Fonts/NotoSerifSC-VF.ttf', subset.Options())
    cut = subset.Subsetter()
    text = ''.join(p.read_text('utf-8') for p in (ROOT/'scripts/Game').rglob('*.lua'))
    cut.populate(text=text)
    cut.subset(face)
    instantiateVariableFont(face, {'wght': 600}, inplace=True)
    names = face['name']
    for record in names.names:
        if record.nameID in (1, 3, 4, 6, 16):
            record.string = 'SeedwakeSerif'.encode(record.getEncoding())
    path = ROOT/'assets/Fonts/SeedwakeSerif.ttf'
    path.parent.mkdir(exist_ok=True)
    face.save(path)


if __name__ == '__main__':
    if '--font' in sys.argv:
        display_font()
    elif '--paper' in sys.argv:
        # The last greenhouse at low tide, Mivo 6b203d890cc1f3bf1705a197.
        paper = Image.open(sys.argv[sys.argv.index('--paper')+1]).convert('RGB')
        paper.save(OUT/'Dusk.jpg', quality=95, subsampling=0)
        wash()
    elif '--plates' in sys.argv:
        plates(sys.argv[sys.argv.index('--plates')+1])
        index_strip()
    elif '--wash' in sys.argv:
        wash()
    else:
        coast()
        index_strip()
        wash()
