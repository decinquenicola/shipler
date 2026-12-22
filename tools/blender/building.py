import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
start()
FY = [0, 3.2, 6.4, 9.6, 12.8, 16.0]; X0, X1, Z0, Z1 = -6.0, 8.0, -4.4, 8.0; SX0, SX1 = -3.6, -1.15
def wall(m, ax, c0, c1, a, b, y0, y1, holes, mt, bev=0.0):
    """parete lungo ax ('x' o 'z') fra a e b, spessore c0..c1, con aperture (h0,h1,k0,k1)"""
    xs = sorted({a, b, *[h[0] for h in holes], *[h[1] for h in holes]})
    for p, q in zip(xs, xs[1:]):
        if q-p < 1e-5: continue
        hs = sorted([(h[2], h[3]) for h in holes if h[0] <= p+1e-6 and h[1] >= q-1e-6]); y = y0
        segs = []
        for (k0, k1) in hs:
            if k0 > y: segs.append((y, k0))
            y = max(y, k1)
        if y < y1: segs.append((y, y1))
        for (u, v) in segs:
            if ax == 'x': m.bb((p, u, c0), (q, v, c1), mt, bev)
            else: m.bb((c0, u, p), (c1, v, q), mt, bev)
def slab(m, y0, y1, rects, mt):
    for (a, b, c, d) in rects: m.bb((a, y0, c), (b, y1, d), mt, 0)
HALL = [(X0, X1, 1.3, Z1), (1.15, X1, Z0, 1.3), (X0, -3.8, Z0, 1.3)]
# ------------------------------------------------ solai, pavimenti, controsoffitti
for i, Y in enumerate(FY):
    top = Y+3.2 if i < 5 else 19.8
    m = M(); fl = 'terrazzo' if i in (0,) else ('terrazzo' if i % 2 == 0 else 'screed')
    slab(m, Y-.02, Y, HALL, fl); slab(m, Y-.02, Y, [(SX0, SX1, 0, 1.3), (-3.8, SX0, Z0, 1.3)], 'stone')
    slab(m, Y-.2 if i else -.5, Y-.02, HALL+[(SX0, SX1, 0, 1.3)], 'render'); m.done('floor%d' % i)
    m = M(); cy = Y+2.8 if i < 5 else Y+3.0
    slab(m, cy, cy+.015, HALL, 'ceiling'); m.done('ceil%d' % i)
    # battiscopa
    m = M(); b = .10
    m.bb((X0, Y, 1.3), (-2.95, Y+b, 1.312), 'stone', .002); m.bb((-1.65, Y, 1.3), (-.5, Y+b, 1.312), 'stone', .002); m.bb((.5, Y, 1.3), (1.15, Y+b, 1.312), 'stone', .002)
    m.bb((1.15, Y, Z0), (1.162, Y+b, 1.312), 'stone', .002); m.bb((X1-.012, Y, Z0), (X1, Y+b, Z1), 'stone', .002); m.bb((X0, Y, Z0), (X0+.012, Y+b, Z1), 'stone', .002); m.bb((1.15, Y, Z0), (X1, Y+b, Z0+.012), 'stone', .002)
    if i: m.bb((X0, Y, Z1-.012), (X1, Y+b, Z1), 'stone', .002)
    m.done('NC_skirt%d' % i)
    # pilastri
    m = M()
    for x, z in ((4.6, 4.2), (4.6, -1.4), (-4.4, 4.2)): m.box((.4, top-Y-.2, .4), (x, (Y+top-.2)/2, z), 'plaster', .012); m.box((.42, .10, .42), (x, Y+.05, z), 'stone', .004)
    m.done('col%d' % i)
    # rivestimento parete ascensore (lato pianerottolo)
    m = M(); lop = (.665, .775, Y+.965, Y+1.235)
    wall(m, 'x', 1.29, 1.30, -1.15, 1.15, Y, top-.2, [(-.5, .5, Y, Y+2.18), lop], 'plaster' if i else 'marble'); wall(m, 'x', 1.285, 1.30, X0, -1.15, Y, top-.2, [(-2.95, -1.65, Y, Y+2.2)], 'plaster')
    m.bb((1.15, Y, Z0), (1.16, top-.2, 1.30), 'plaster', 0); m.done('hallwall%d' % i)
    m = M(); wall(m, 'x', 1.1, 1.29, -1.15, 1.15, Y-.2 if i else Y-1.6, Y+3.0 if i < 5 else 19.8, [(-.5, .5, Y, Y+2.18), lop], 'concrete2'); m.done('shaftfront%d' % i)
    # vano scale: parete frontale con passaggio
    m = M(); wall(m, 'x', 1.1, 1.285, -3.8, -1.15, Y-.2 if i else Y, Y+3.0 if i < 5 else 19.8, [(-2.95, -1.65, Y, Y+2.2)], 'plaster')
    for x in (-2.95, -1.65): m.bb((x-.02, Y, 1.08), (x+.02, Y+2.2, 1.32), 'alu', .003)
    m.bb((-2.97, Y+2.18, 1.08), (-1.63, Y+2.22, 1.32), 'alu', .003); m.done('stairfront%d' % i)
# ------------------------------------------------ vano corsa
for i in range(7):
    a = -1.6 if i == 0 else (i-1)*3.2+1.6; b = min(i*3.2+1.6, 19.8) if i < 6 else 19.8
    m = M(); m.bb((-1.15, a, -1.3), (-.95, b, 1.1), 'concrete2', 0); m.bb((.95, a, -1.3), (1.15, b, 1.1), 'concrete2', 0); m.bb((-.95, a, -1.3), (.95, b, -1.1), 'concrete2', 0); m.done('shaft%d' % i)
m = M(); m.bb((-1.15, -1.6, -1.3), (1.15, -1.4, 1.3), 'concrete2', 0); m.done('pitfloor')
# ------------------------------------------------ scale
H2 = 0
def flight(m, c, x0, x1, z0, dz, y0, rise, n=10):
    for k in range(n):
        za, zb = z0+dz*k, z0+dz*(k+1); y = y0+rise*(k+1)
        m.bb((x0, y-.03, za-math.copysign(.02, dz)), (x1, y, zb), 'stone', .004); m.bb((x0, y-rise, za), (x1, y-.03, za+math.copysign(.02, dz)), 'stone', .001)
    zE = z0+dz*n; yE = y0+rise*n; t = .16
    m.prism([(z0, y0-.02), (zE, yE-.02-rise), (zE, yE-.02-rise-t), (z0+dz*.6, y0-t*.35)], x1-x0, ((x0+x1)/2, 0, 0), 'x', 'render')
    c.prism([(z0-dz*.9, y0), (zE, yE), (zE, yE-.1), (z0-dz*.9, y0-.1)], x1-x0, ((x0+x1)/2, 0, 0), 'x', 'render')
for i in range(6):
    Y = FY[i]; h = 3.2 if i < 5 else 4.0; r = h/20; m = M(); c = M()
    flight(m, c, -2.30, SX1, 0.0, -.28, Y, r); flight(m, c, SX0, -2.45, -2.8, .28, Y+h/2, r)
    m.done('NC_stair%d' % i); c.done('COL_ramp%d' % i)
    m = M(); m.bb((SX0, Y+h/2-.18, -4.2), (SX1, Y+h/2-.02, -2.8), 'render', 0); m.bb((SX0, Y+h/2-.02, -4.2), (SX1, Y+h/2, -2.8), 'stone', 0); m.done('landing%d' % i)
    # ringhiera nel pozzo scale
    m = M()
    def rail_(x, z0, y0, z1, y1):
        n = 11
        for k in range(n+1):
            z = z0+(z1-z0)*k/n; y = y0+(y1-y0)*k/n; m.cyl(.008, .92, (x, y+.46, z), 'y', 'paint_black', 0, 10)
        m.tube([(x, y0+.94, z0), (x, y1+.94, z1)], .021, 'wood', 14); m.tube([(x, y0+.10, z0), (x, y1+.10, z1)], .010, 'paint_black', 8)
    rail_(-2.335, .0, Y+r*.5, -2.8, Y+h/2+r*.3); rail_(-2.415, -2.8, Y+h/2+r*.5, 0, Y+h+r*.3)
    m.tube([(-2.335, Y+h/2+r*.3+.94, -2.8), (-2.335, Y+h/2+r*.4+.94, -2.86), (-2.375, Y+h/2+r*.4+.94, -2.89), (-2.415, Y+h/2+r*.4+.94, -2.86), (-2.415, Y+h/2+r*.5+.94, -2.8)], .021, 'wood', 14)
    m.done('NC_rail%d' % i)
    c = M(); c.prism([(0, Y), (-2.8, Y+h/2), (-2.8, Y+h/2+1.0), (0, Y+1.0)], .1, (-2.375, 0, 0), 'x', 'render'); c.prism([(-2.8, Y+h/2), (0, Y+h), (0, Y+h+1.0), (-2.8, Y+h/2+1.0)], .1, (-2.375, 0, 0), 'x', 'render'); c.done('COL_rail%d' % i)
m = M()
for z in [k*.1 for k in range(1, 0)]: pass
m.tube([(-2.335, 20.94, .02), (-1.17, 20.94, .02)], .021, 'wood', 14)
for k in range(12): m.cyl(.008, .92, (-2.335+k*.105, 20.46, .02), 'y', 'paint_black', 0, 10)
m.bb((SX0, 19.8, 0), (SX1, 20.0, 1.3), 'stone', 0); m.done('toplanding')
for i in range(7):   # pareti del vano scale
    a, b = i*3.2, min((i+1)*3.2, 22.8) if i < 6 else 22.8
    m = M(); m.bb((-3.8, a, Z0), (-3.6, b, 1.1), 'plaster', 0); wall(m, 'z', -1.162, -1.15, -4.2, 1.1, a, b, [(.22, 1.1, 20.0, 22.1)] if i == 6 else [], 'plaster'); m.done('stairwall%d' % i)   # in cima resta libero il varco della sala macchina
# ------------------------------------------------ facciate: doppio strato con le stesse aperture
def window(ax, c, h, inward):
    a, b, y0, y1 = h; m = M(); t = .035
    def bx(p, q, y, z, d0, d1, mt):
        if ax == 'x': m.bb((p, y, c+d0), (q, z, c+d1), mt, .003)
        else: m.bb((c+d0, y, p), (c+d1, z, q), mt, .003)
    for (p, q, y, z) in ((a, b, y0, y0+t), (a, b, y1-t, y1), (a, a+t, y0, y1), (b-t, b, y0, y1)): bx(p, q, y, z, -.035, .035, 'paint_dark')
    n = max(1, round((b-a)/1.1))
    for k in range(1, n): x = a+(b-a)*k/n; bx(x-.02, x+.02, y0, y1, -.03, .03, 'paint_dark')
    if y1-y0 > 2.3: bx(a, b, y0+2.15, y0+2.19, -.03, .03, 'paint_dark')
    bx(a-.03, b+.03, y0-.03, y0, *((.0, .20) if inward > 0 else (-.20, .0)), 'stone')
    m.done('NC_win'); g = M()
    if ax == 'x': g.bb((a+t, y0+t, c-.005), (b-t, y1-t, c+.005), 'glass', 0)
    else: g.bb((c-.005, y0+t, a+t), (c+.005, y1-t, b-t), 'glass', 0)
    g.done('glass_win')
def facade(nm, ax, out, inn, a, b, y0, y1, holes, mo, mi, inward):
    mid = out+(inn-out)*.45; m = M(); wall(m, ax, min(out, mid), max(out, mid), a, b, y0, y1, holes, mo); m.done(nm+'_o')
    m = M(); wall(m, ax, min(inn, mid), max(inn, mid), a, b, y0, y1, holes, mi); m.done(nm+'_i')
    for h in holes:
        if h[2]-y0 > .1: window(ax, mid, h, inward)   # le aperture a filo pavimento sono porte: niente vetrata fissa
for i, Y in enumerate(FY):
    y1 = Y+3.2 if i < 5 else 19.8+.9; up = i > 0
    # fronte z=8
    hs = [(-5.2, -2.6, Y+.9, Y+2.5), (-1.9, 1.9, Y+.3, Y+2.6), (2.7, 4.3, Y+.9, Y+2.5), (5.2, 7.3, Y+.9, Y+2.5)] if up else [(-5.4, -1.0, .3, 2.7), (-.6, 1.4, 0, 2.55), (1.8, 4.3, .3, 2.7), (4.9, 7.6, .3, 2.7)]
    facade('fF%d' % i, 'x', Z1+.3, Z1, X0-.3, X1+.3, Y, y1, hs, 'brick' if up else 'render', 'plaster', -1)
    hs = [(1.9, 3.9, Y+.9, Y+2.5), (5.2, 7.2, Y+.9, Y+2.5), (-5.6, -4.2, Y+.9, Y+2.5)] + ([(-3.0, -1.75, Y+2.35, Y+3.15)] if i < 5 else [])
    facade('fB%d' % i, 'x', Z0-.3, Z0, X0-.3, X1+.3, Y, y1, [h for h in hs if h[3] <= y1], 'brick' if up else 'render', 'plaster', 1)
    hs = [(-2.9, -1.1, Y+.9, Y+2.5), (.6, 2.4, Y+.9, Y+2.5), (4.6, 6.6, Y+.9, Y+2.5)]
    facade('fR%d' % i, 'z', X1+.3, X1, Z0, Z1, Y, y1, hs, 'brick' if up else 'render', 'plaster', -1)
    facade('fL%d' % i, 'z', X0-.3, X0, Z0, Z1, Y, y1, [(-2.9, -1.1, Y+.9, Y+2.5), (4.0, 6.6, Y+.9, Y+2.5)], 'brick' if up else 'render', 'plaster', 1)
    m = M(); m.bb((X0-.34, y1-.12 if i < 5 else 19.7, Z1+.3), (X1+.34, y1+.08 if i < 5 else 19.9, Z1+.36), 'render', .004); m.bb((X1+.3, y1-.12 if i < 5 else 19.7, Z0-.36), (X1+.36, y1+.08 if i < 5 else 19.9, Z1+.36), 'render', .004); m.bb((X0-.36, y1-.12 if i < 5 else 19.7, Z0-.36), (X0-.3, y1+.08 if i < 5 else 19.9, Z1+.36), 'render', .004); m.done('NC_cornice%d' % i)
# parete dietro al vano ascensore -> chiude i solai
# ------------------------------------------------ copertura, sala macchina
m = M(); R = [(X0, X1, 2.8, Z1), (3.6, X1, Z0, 2.8), (X0, -3.8, Z0, 2.8), (-3.8, -1.15, 1.5, 2.8)]
slab(m, 19.8, 20.0, R, 'screed'); m.done('roof')
m = M(); hx, z1a, z1b, z2a, z2b = .17, .03, .27, -1.0, -.76   # asole funi
MR = [(-1.15, 3.6, 1.3-.0, 2.8), (1.15, 3.6, -2.1, 1.3), (-1.15, 1.15, -2.1, -1.1)]
slab(m, 19.8, 20.0, MR, 'paint_floor'); gx0, gx1, gz0, gz1 = -.86, -.74, -.60, -.20
def grid(m, X, Z, holes, y0, y1, mt):
    xs = sorted({*X, *[h[0] for h in holes], *[h[1] for h in holes]}); zs = sorted({*Z, *[h[2] for h in holes], *[h[3] for h in holes]})
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(zs, zs[1:]):
            if not any(h[0] <= a+1e-6 and h[1] >= b-1e-6 and h[2] <= c+1e-6 and h[3] >= d-1e-6 for h in holes): m.bb((a, y0, c), (b, y1, d), mt, 0)
HO = [(-hx, hx, z1a, z1b), (-hx, hx, z2a, z2b), (gx0, gx1, gz0, gz1)]
grid(m, (-1.15, 1.15), (-1.1, 1.3), HO, 19.8, 20.0, 'paint_floor')
for h in HO:
    for a, c in (((h[0]-.02, h[2]-.02), (h[1]+.02, h[2])), ((h[0]-.02, h[3]), (h[1]+.02, h[3]+.02)), ((h[0]-.02, h[2]), (h[0], h[3])), ((h[1], h[2]), (h[1]+.02, h[3]))): m.bb((a[0], 20.0, a[1]), (c[0], 20.05, c[1]), 'paint_yellow', .002)
m.done('mrfloor')
YR, YM = 20.0, 22.6
m = M(); wall(m, 'z', -1.15, -1.05, -2.1, 2.7, YR, YM, [(.22, 1.14, YR, YR+2.1)], 'render'); wall(m, 'x', -2.1, -1.9, -1.15, 3.6, YR, YM, [], 'render')
wall(m, 'x', 2.6, 2.8, -1.15, 3.6, YR, YM, [(.4, 1.6, YR+1.1, YR+1.9)], 'render'); wall(m, 'z', 3.4, 3.6, -1.9, 2.6, YR, YM, [(-.6, .6, YR+1.3, YR+2.0)], 'render'); m.bb((-1.35, YM, -2.3), (3.8, YM+.2, 3.0), 'render', .004); m.done('mr_walls')
window('x', 2.7, (.4, 1.6, YR+1.1, YR+1.9), -1); window('z', 3.5, (-.6, .6, YR+1.3, YR+2.0), -1)
m = M()
for z in (.22, 1.14): m.bb((-1.17, YR, z-.03), (-1.03, YR+2.13, z+.03), 'paint_black', .003)
m.bb((-1.17, YR+2.1, .19), (-1.03, YR+2.16, 1.17), 'paint_black', .003); m.done('NC_mrframe')
m = M(); m.bb((-.02, .01, 0), (.02, 2.08, .86), 'paint_grey', .003); m.box((.06, .03, .12), (.03, 1.0, .77), 'chrome', .005); m.box((.002, .2, .2), (-.021, 1.55, .43), 'label_volt', 0); m.done('N_mrdoor', None, (-1.10, YR, .25))
m = M(); wall(m, 'x', 1.3, 1.5, -3.8, -1.15, YR, YM, [(-2.95, -1.95, YR, YR+2.1)], 'render'); wall(m, 'z', -4.0, -3.8, -4.4, 1.5, YR-.2, YM, [], 'render'); wall(m, 'x', -4.6, -4.4, -4.0, -.95, 20.7, YM, [], 'render'); wall(m, 'z', -1.15, -1.05, -4.4, -2.1, YR, YM, [(-3.8, -2.8, YR+.9, YR+1.8)], 'render'); m.bb((-4.1, YM, -4.7), (-.9, YM+.2, 1.6), 'render', .004); m.done('stairtop'); window('z', -1.1, (-3.8, -2.8, YR+.9, YR+1.8), 1)
m = M()  # colmo parapetti
m.bb((X0-.35, 20.7, Z1-.03), (X1+.35, 20.76, Z1+.35), 'stone', .004); m.bb((X1-.03, 20.7, Z0-.3), (X1+.35, 20.76, Z1), 'stone', .004); m.bb((X0-.35, 20.7, Z0-.3), (X0+.03, 20.76, Z1), 'stone', .004); m.bb((-.95, 20.7, Z0-.35), (X1, 20.76, Z0+.03), 'stone', .004); m.done('coping')
m = M()  # tetto: sfiati e unita' esterne
for x, z in ((5.6, 5.8), (6.8, 5.8)):
    m.box((.95, .75, .36), (x, 20.45, z), 'paint_white', .01); m.ring(.30, .27, .02, (x-.12, 20.45, z+.185), 'z', 'plastic_grey')
    for k in range(5): m.torus(.05+.05*k, .003, (x-.12, 20.45, z+.19), 'z', 'plastic_black', 32, 6)
    m.box((.8, .08, .3), (x, 20.04, z), 'rubber')
m.cyl(.08, .8, (-4.8, 20.4, 5.8), 'y', 'galv'); m.cyl(.13, .05, (-4.8, 20.85, 5.8), 'y', 'galv'); m.done('roofstuff')
# ------------------------------------------------ ingresso
m = M()
for x in (-.6, .4-.0, 1.4): m.bb((x-.03, 0, 8.10), (x+.03, 2.55, 8.17), 'alu', .003)
m.bb((-.6, 2.49, 8.10), (1.4, 2.55, 8.17), 'alu', .003); m.bb((-.6, 2.10, 8.10), (1.4, 2.15, 8.17), 'alu', .003); m.done('NC_entry')
m = M(); m.bb((-.57, 2.15, 8.13), (1.37, 2.49, 8.14), 'glass', 0); m.bb((-.57, .02, 8.13), (.37, 2.10, 8.14), 'glass', 0); m.cyl(.014, .5, (.28, 1.1, 8.08), 'y', 'chrome'); m.done('glass_entry')
m = M(); m.bb((0, .02, -.006), (-.97, 2.10, .006), 'glass', 0); m.bb((0, .0, -.02), (-.97, .08, .02), 'alu', .002); m.cyl(.014, .5, (-.88, 1.1, .05), 'y', 'chrome'); m.done('N_entrydoor', None, (1.37, 0, 8.135))
m = M(); m.bb((-1.4, 2.75, 8.3), (2.2, 2.90, 9.8), 'paint_dark', .01); m.done('NC_canopy'); m = M(); m.bb((-1.0, -.0, 6.5), (1.8, .008, 7.8), 'rubber', .002); m.done('NC_mat')
# ------------------------------------------------ esterno
m = M(); m.bb((-60, -.52, 8.3), (60, -.02, 14), 'paving', 0); m.bb((-60, -.52, -40), (X0-.3, -.05, 8.3), 'grass', 0); m.bb((X1+.3, -.52, -40), (60, -.05, 8.3), 'grass', 0); m.bb((X0-.3, -.52, -40), (X1+.3, -.05, Z0-.3), 'grass', 0)
m.bb((-60, -.52, 14), (60, -.02, 14.2), 'stone', .01); m.bb((-60, -.6, 14.2), (60, -.14, 22), 'asphalt', 0); m.bb((-60, -.52, 22), (60, -.02, 22.2), 'stone', .01); m.bb((-60, -.52, 22.2), (60, -.02, 27), 'paving', 0)
for k in range(-14, 15): m.bb((k*4-.9, -.14, 18.02), (k*4+.9, -.138, 18.16), 'paint_white', 0)
m.done('ground')
import random; random.seed(7); x = -58
while x < 56:
    w = random.uniform(10, 18); n = random.randint(3, 7); h = n*3.2+1; mt = random.choice(['brick', 'render', 'render', 'plaster']); m = M(); m.bb((x, -.1, 27), (x+w, h, 39), mt, .02); m.bb((x-.15, h, 26.85), (x+w+.15, h+.25, 39), 'stone', .01)
    c = int(w/2.6)
    for r in range(n):
        for k in range(c):
            wx = x+(k+.5)*w/c; m.bb((wx-.6, r*3.2+1.0, 26.95), (wx+.6, r*3.2+2.6, 27.01), 'window_far', .0); m.bb((wx-.7, r*3.2+.9, 26.85), (wx+.7, r*3.2+1.0, 27.0), 'stone', 0)
    m.done('NC_far'); x += w+random.choice([0, 0, 5])
for (px, pz) in ((-9.5, 11.5), (11.5, 11.5)):   # lampioni
    m = M(); m.cyl(.06, 5, (px, 2.5, pz), 'y', 'paint_dark', .01, r2=.04); m.box((.5, .06, .18), (px+.2, 5.02, pz), 'paint_dark', .01); m.done('NC_lamp')
save('building')
