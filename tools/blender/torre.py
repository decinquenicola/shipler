import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
# Grattacielo. Uso: blender -b -P torre.py -- [piano|esterno|cima|porte|vano|cabina|macchina|arredi]
P, N, TR = 3.5, 51, 175.0; YR, YM = 178.5, 180.5; YB = -3.2
X0, X1, Z0, Z1 = -14.0, 14.0, 1.3, 23.3          # pianta del piano
SHX0, SHX1, SHZ = -1.75, 1.45, -1.55             # interno del vano
SX0, SX1 = -2.9, -.45; CZ0, CZ1 = 7.0, 12.7      # nucleo scale
CWX, CWZ = -1.52, .10; B = 'brushed'

def wall(m, ax, c0, c1, a, b, y0, y1, holes, mt, bev=0.0):
    xs = sorted({a, b, *[h[0] for h in holes], *[h[1] for h in holes]})
    for p, q in zip(xs, xs[1:]):
        if q-p < 1e-5: continue
        y = y0; segs = []
        for (k0, k1) in sorted([(h[2], h[3]) for h in holes if h[0] <= p+1e-6 and h[1] >= q-1e-6]):
            if k0 > y: segs.append((y, k0))
            y = max(y, k1)
        if y < y1: segs.append((y, y1))
        for (u, v) in segs: m.bb((p, u, c0), (q, v, c1), mt, bev) if ax == 'x' else m.bb((c0, u, p), (c1, v, q), mt, bev)
def slab(m, y0, y1, rects, mt):
    for (a, b, c, d) in rects: m.bb((a, y0, c), (b, y1, d), mt, 0)
def flight(m, c, x0, x1, z0, dz, y0, rise, n=10, mt='stone', under='render'):
    for k in range(n):
        za, zb = z0+dz*k, z0+dz*(k+1); y = y0+rise*(k+1)
        m.bb((x0, y-.03, za-math.copysign(.02, dz)), (x1, y, zb), mt, .004); m.bb((x0, y-rise, za), (x1, y-.03, za+math.copysign(.02, dz)), mt, .001)
    zE = z0+dz*n; yE = y0+rise*n; t = .16
    if under: m.prism([(z0, y0-.02), (zE, yE-.02-rise), (zE, yE-.02-rise-t), (z0+dz*.6, y0-t*.35)], x1-x0, ((x0+x1)/2, 0, 0), 'x', under)
    c.prism([(z0-dz*.9, y0), (zE, yE), (zE, yE-.1), (z0-dz*.9, y0-.1)], x1-x0, ((x0+x1)/2, 0, 0), 'x', 'render')
def grid(m, X, Z, holes, y0, y1, mt):
    xs = sorted({*X, *[h[0] for h in holes], *[h[1] for h in holes]}); zs = sorted({*Z, *[h[2] for h in holes], *[h[3] for h in holes]})
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(zs, zs[1:]):
            if not any(h[0] <= a+1e-6 and h[1] >= b-1e-6 and h[2] <= c+1e-6 and h[3] >= d-1e-6 for h in holes): m.bb((a, y0, c), (b, y1, d), mt, 0)
# montanti della facciata: dietro (lato vano) a sinistra e a destra, poi gli altri tre lati
BACK = [-14+k*12.05/8 for k in range(9)], [1.65+k*12.35/8 for k in range(9)]
DOOR = (BACK[1][2], BACK[1][3])                  # campata dell'ingresso
LOP = (.865, .975, .965, 1.235)

# ================================================================= piano tipo
def piano():
    start(); RING = [(X0, X1, Z0, CZ0), (X0, -3.1, CZ0, Z1), (3.1, X1, CZ0, Z1), (-3.1, 3.1, CZ1, Z1)]
    m = M(); slab(m, -.30, -.02, RING+[(SX0, SX1, 7.0, 8.3)], 'render'); slab(m, -.02, 0, [(SX0, SX1, 7.0, 8.3)], 'stone'); m.done('slab')
    m = M(); slab(m, -.02, 0, RING[:1], 'terrazzo'); slab(m, -.02, 0, RING[1:], 'carpet'); m.done('T_floor')
    m = M(); slab(m, -.02, 0, RING, 'marble'); m.done('L_floor')
    m = M(); slab(m, 2.95, 2.965, RING, 'ceiling')
    m.done('ceil')
    m = M()   # apparecchi a soffitto: una sola mesh, si accende tutta insieme
    for x in (-11.2, -7.6, -4.6, 0, 4.6, 7.6, 11.2):
        for z in (3.9, 9.4, 14.6, 19.8):
            if abs(x) < 3.2 and z == 9.4: continue
            m.box((1.18, .03, .28), (x, 2.945, z), 'alu', .003); m.box((1.13, .01, .24), (x, 2.928, z), 'lamp_hall', .002)
    m.done('NC_lamps')
    # nucleo: scale e locale tecnico
    m = M(); wall(m, 'x', 7.0, 7.2, -3.1, 3.1, -.3, 3.2, [(-2.3, -1.0, 0, 2.2)], 'plaster'); wall(m, 'x', 12.5, 12.7, -3.1, 3.1, -.3, 3.2, [], 'plaster')
    for a, b in ((-3.1, -2.9), (-.45, -.25), (2.9, 3.1)): m.bb((a, -.3, 7.2), (b, 3.2, 12.5), 'plaster', 0)
    m.done('core')
    m = M(); m.bb((-3.12, 0, 6.985), (-2.34, 2.95, 7.0), 'accent', .001); m.bb((-.96, 0, 6.985), (3.12, 2.95, 7.0), 'accent', .001); m.bb((-2.34, 2.24, 6.985), (-.96, 2.95, 7.0), 'accent', .001)
    m.bb((-3.115, 0, 6.985), (-3.1, 2.95, 12.71), 'accent', .001); m.bb((3.1, 0, 6.985), (3.115, 2.95, 12.71), 'accent', .001); m.bb((-3.115, 0, 12.7), (3.115, 2.95, 12.715), 'accent', .001); m.done('NC_accent')
    m = M()
    for x in (-2.3, -1.0): m.bb((x-.03, 0, 6.97), (x+.03, 2.23, 7.22), 'alu', .003)
    m.bb((-2.33, 2.2, 6.97), (-.97, 2.25, 7.22), 'alu', .003); m.bb((.9, 0, 6.965), (1.9, 2.1, 6.985), 'paint_grey', .003); m.cyl(.012, .12, (1.0, 1.02, 6.94), 'x', 'chrome'); m.done('NC_coretrim')
    m = M()   # colonne e battiscopa
    for x in (-8.4, 8.4):
        for z in (5.6, 12.0, 18.4): m.cyl(.30, 2.96, (x, 1.48, z), 'y', 'render', 0, 28); m.cyl(.315, .10, (x, .05, z), 'y', 'steel', .003, 28)
    m.done('cols')
    # parete dell'ascensore, lato piano e lato vano
    m = M(); wall(m, 'x', 1.10, 1.285, -1.95, 1.65, -.3, 3.2, [(-.55, .55, 0, 2.2), LOP], 'concrete2'); m.done('front')
    m = M(); wall(m, 'x', 1.285, 1.30, -1.95, 1.65, 0, 2.95, [(-.55, .55, 0, 2.2), LOP], 'marble'); m.done('front_clad')
    # scale
    r = P/20; m = M(); c = M(); flight(m, c, -1.60, SX1, 8.3, .28, 0, r); flight(m, c, SX0, -1.75, 11.1, -.28, P/2, r)
    m.done('NC_stair'); c.done('COL_ramp')
    m = M(); m.bb((SX0, P/2-.18, 11.1), (SX1, P/2-.02, 12.5), 'render', 0); m.bb((SX0, P/2-.02, 11.1), (SX1, P/2, 12.5), 'stone', 0); m.done('landing')
    m = M()
    def rail_(x, z0, y0, z1, y1):
        for k in range(12):
            t = k/11; m.cyl(.008, .92, (x, y0+(y1-y0)*t+.46, z0+(z1-z0)*t), 'y', 'paint_black', 0, 8)
        m.tube([(x, y0+.94, z0), (x, y1+.94, z1)], .021, 'wood', 12); m.tube([(x, y0+.10, z0), (x, y1+.10, z1)], .010, 'paint_black', 8)
    h = P/2; rail_(-1.635, 8.3, r*.5, 11.1, h+r*.3); rail_(-1.715, 11.1, h+r*.5, 8.3, P+r*.3)
    m.tube([(-1.635, h+r*.3+.94, 11.1), (-1.635, h+r*.4+.94, 11.16), (-1.675, h+r*.4+.94, 11.19), (-1.715, h+r*.4+.94, 11.16), (-1.715, h+r*.5+.94, 11.1)], .021, 'wood', 12); m.done('NC_rail')
    c = M(); c.prism([(8.3, 0), (11.1, h), (11.1, h+1), (8.3, 1)], .1, (-1.675, 0, 0), 'x', 'render'); c.prism([(11.1, h), (8.3, P), (8.3, P+1), (11.1, h+1)], .1, (-1.675, 0, 0), 'x', 'render'); c.done('COL_rail')
    m = M(); m.box((.30, .06, .30), (-1.67, 3.17, 7.75), 'plastic_white', .01); m.box((.26, .02, .26), (-1.67, 3.135, 7.75), 'lamp_hall', .004); m.box((.30, .06, .30), (-1.67, h-.21, 11.8), 'plastic_white', .01); m.box((.26, .02, .26), (-1.67, h-.245, 11.8), 'lamp_hall', .004); m.done('NC_slamps')
    # vetri trasparenti dei piani vicini
    def glass(n, hole):
        m = M(); y0, y1 = 0, 2.95
        wall(m, 'x', 1.20, 1.215, X0, -1.95, y0, y1, [], 'glass'); wall(m, 'x', 1.20, 1.215, 1.65, X1, y0, y1, [(DOOR[0], DOOR[1], 0, 2.95)] if hole else [], 'glass'); wall(m, 'x', Z1, Z1+.015, X0, X1, y0, y1, [], 'glass')
        for x in (X0-.015, X1): m.bb((x, y0, 1.2), (x+.015, y1, Z1), 'glass', 0)
        m.done(n)
    glass('T_glass', False); glass('L_glass', True)
    m = M()   # corrimano lungo le vetrate
    for a, b in (((X0+.15, 1.0, 1.42), (-2.1, 1.0, 1.42)), ((1.8, 1.0, 1.42), (X1-.15, 1.0, 1.42)), ((X0+.15, 1.0, Z1-.15), (X1-.15, 1.0, Z1-.15)), ((X0+.15, 1.0, 1.42), (X0+.15, 1.0, Z1-.15)), ((X1-.15, 1.0, 1.42), (X1-.15, 1.0, Z1-.15))):
        m.tube([a, b], .02, 'chrome', 12); L = max(abs(a[0]-b[0]), abs(a[2]-b[2])); n = int(L/2.2)
        for k in range(n+1): t = k/n; m.cyl(.011, 1.0, (a[0]+(b[0]-a[0])*t, .5, a[2]+(b[2]-a[2])*t), 'y', 'chrome', 0, 10)
    m.done('T_rail')
    # tre allestimenti: A uffici, B cantiere, C sale riunioni
    def desk(m, x, z, s):
        m.box((1.5, .03, .75), (x, .735, z), 'wood', .004)
        for a in (-.7, .7):
            for b in (-.32, .32): m.box((.04, .72, .04), (x+a, .36, z+b), 'paint_white', .003)
        m.box((.56, .34, .02), (x, 1.08, z+s*.18), 'plastic_black', .006); m.box((.53, .30, .004), (x, 1.085, z+s*.168), 'glass_black', .001); m.box((.04, .18, .04), (x, .84, z+s*.2), 'plastic_dgrey', .003); m.box((.22, .012, .16), (x, .756, z+s*.2), 'plastic_dgrey', .003); m.box((.42, .02, .13), (x, .76, z-s*.12), 'plastic_dgrey', .003)
    def chair(m, x, z, a):
        r = rot(0, a, 0); m.box((.46, .07, .46), (x, .47, z), 'fabric', .02, r); o = r @ Vector((0, 0, -.22)); m.box((.44, .52, .06), (x+o.x, .80, z+o.z), 'fabric', .02, r); m.cyl(.025, .40, (x, .25, z), 'y', 'chrome')
        for k in range(5): t = 2*math.pi*k/5; m.box((.28, .025, .04), (x+.14*math.cos(t), .06, z+.14*math.sin(t)), 'plastic_black', .004, rot(0, -math.degrees(t), 0))
    m = M(); c = M()
    for x in (-11.4, -5.6, 5.6, 11.4):
        for z in (10.4, 15.6, 20.2): desk(m, x, z, 1); chair(m, x, z-.75, 0); c.bb((x-.75, 0, z-.4), (x+.75, .78, z+.4), 'render', 0)
    m.done('NC_VA_desks'); c.done('COL_VA_desks')
    m = M(); c = M()
    for x in (-11.0, 10.2): m.bb((x-.6, 0, 16), (x+.6, .14, 17), 'wood', .004); m.box((1.1, .55, .9), (x, .42, 16.5), 'cardboard', .01); m.box((.8, .4, .7), (x+.1, .9, 16.45), 'cardboard', .01, rot(0, 9, 0)); c.bb((x-.6, 0, 16), (x+.6, 1.1, 17), 'render', 0)
    for k in range(5): m.box((2.5, .0125, 1.2), (6.2, .06+k*.016, 19.6), 'plaster', 0)
    m.box((.1, .05, 1.2), (5.3, .025, 19.6), 'wood'); m.box((.1, .05, 1.2), (7.1, .025, 19.6), 'wood'); c.bb((4.9, 0, 19), (7.5, .15, 20.2), 'render', 0)
    for k in range(9): m.box((.05, 2.93, .075), (-10.5+k*.6, 1.465, 13.6), 'galv', .002)
    m.box((4.9, .04, .08), (-8.1, .02, 13.6), 'galv', .002); m.box((4.9, .04, .08), (-8.1, 2.92, 13.6), 'galv', .002); m.box((1.2, 2.4, .013), (-9.9, 1.25, 13.655), 'plaster', 0); m.box((1.2, 2.4, .013), (-8.7, 1.25, 13.655), 'plaster', 0); c.bb((-10.6, 0, 13.5), (-5.6, 2.9, 13.7), 'render', 0)
    m.done('NC_VB_site'); c.done('COL_VB_site')
    m = M(); g = M(); c = M()
    for s in (-1, 1):
        for z in (14.0, 21.0): g.bb((s*5.2, .05, z), (s*13.8, 2.9, z+.012), 'glass', 0); m.bb((s*5.2, 0, z-.02), (s*13.8, .05, z+.032), 'paint_dark', .002); m.bb((s*5.2, 2.9, z-.02), (s*13.8, 2.95, z+.032), 'paint_dark', .002); c.bb((s*5.2, 0, z-.03), (s*13.8, 2.9, z+.04), 'render', 0)
        g.bb((s*5.2, .05, 15.4), (s*5.212, 2.9, 21), 'glass', 0); m.bb((s*5.18, 0, 14), (s*5.23, 2.95, 14.05), 'paint_dark', .002); m.bb((s*5.18, 0, 15.35), (s*5.23, 2.95, 15.4), 'paint_dark', .002); c.bb((s*5.15, 0, 15.4), (s*5.25, 2.9, 21), 'render', 0)
        m.box((4.2, .04, 1.3), (s*9.6, .74, 17.5), 'wood', .008); m.box((.5, .7, .5), (s*8.4, .36, 17.5), 'paint_dark', .01); m.box((.5, .7, .5), (s*10.8, .36, 17.5), 'paint_dark', .01); c.bb((s*7.5, 0, 16.85), (s*11.7, .78, 18.15), 'render', 0)
        for k in range(4): chair(m, s*(8.1+k*1.0), 16.5, 0); chair(m, s*(8.1+k*1.0), 18.5, 180)
        m.box((.05, .85, 1.5), (s*13.7, 1.5, 17.5), 'glass_black', .004)
    m.done('NC_VC_rooms'); g.done('NC_VC_glass'); c.done('COL_VC_rooms')
    # atrio al piano terra
    m = M(); c = M()
    m.bb((-8.0, 0, 8.6), (-5.2, 1.08, 9.3), 'accent', .01); m.bb((-8.1, 1.08, 8.5), (-5.1, 1.13, 9.45), 'marble', .006); m.bb((-8.0, 0, 8.55), (-5.2, .1, 8.6), 'steel', .002); m.box((.5, .32, .02), (-6.8, 1.33, 9.2), 'plastic_black', .005, rot(0, 0, 0)); c.bb((-8.1, 0, 8.5), (-5.1, 1.13, 9.45), 'render', 0)
    for x, z in ((8.2, 9.2), (8.2, 13.4)):
        for s in (-1, 1): m.box((2.0, .30, .80), (x, .25, z+s*1.1), 'fabric', .05); m.box((2.0, .42, .20), (x, .58, z+s*1.42), 'fabric', .05); c.bb((x-1, 0, z+s*1.1-.42), (x+1, .8, z+s*1.1+.42), 'render', 0)
        m.box((1.0, .03, .6), (x, .40, z), 'glass_black', .004); m.box((.9, .38, .05), (x, .19, z), 'chrome', .004)
    for x, z in ((-3.9, 6.2), (3.9, 6.2), (12.9, 2.4), (-12.9, 2.4), (12.9, 20), (-12.9, 20)):
        m.lathe([(0, 0), (.24, 0), (.32, .55), (.30, .55), (.29, .50), (0, .50)], (x, 0, z), 'y', 'paint_white', 28); c.bb((x-.3, 0, z-.3), (x+.3, 1.2, z+.3), 'render', 0); m.cyl(.03, .7, (x, .8, z), 'y', 'wood')
        for k in range(46):
            a = k*2.4; q = .10+.34*((k*7) % 11)/11; m.box((.16, .006, .07), (x+q*math.cos(a), .95+.9*k/46, z+q*math.sin(a)), 'plant', 0, rot(28*math.sin(k*1.7), math.degrees(-a), 22))
    m.done('NC_VL_lobby'); c.done('COL_VL_lobby'); save('t_piano')

# ================================================================= moduli esterni ripetuti
def esterno():
    start(); m = M(); D = .16
    def mull(x, z, ax):
        s = (.06, 3.5, D) if ax == 'x' else (D, 3.5, .06); m.box(s, (x, 1.75-.35, z), 'paint_dark', 0)
    for side in BACK:
        for x in side: mull(x, 1.14, 'x')
    for k in range(19): mull(X0+k*28/18, Z1+.06, 'x')
    for k in range(15): z = 1.2+k*(Z1-1.2)/14; mull(X0-.06, z, 'z'); mull(X1+.06, z, 'z')
    for (y0, y1) in ((-.38, 0.0), (2.95, 3.12)):
        for a, b in ((X0-.05, -1.95), (1.65, X1+.05)): m.bb((a, y0, 1.12), (b, y1, 1.215), 'spandrel', 0)
        m.bb((X0-.05, y0, Z1), (X1+.05, y1, Z1+.08), 'spandrel', 0)
        for x in (X0-.08, X1): m.bb((x, y0, 1.2), (x+.08, y1, Z1), 'spandrel', 0)
    m.done('X_frame')
    m = M()
    for a, b in ((X0, -1.95), (1.65, X1)): m.bb((a, 0, 1.19), (b, 2.95, 1.21), 'facade_glass', 0)
    m.bb((X0, 0, Z1), (X1, 2.95, Z1+.02), 'facade_glass', 0)
    for x in (X0-.02, X1): m.bb((x, 0, 1.2), (x+.02, 2.95, Z1), 'facade_glass', 0)
    m.done('X_glass')
    m = M(); a, b, z = SHX0-.10, SHX1+.10, SHZ-.10
    for x in (a, b):
        for q in (z, 1.17): m.box((.15, 3.5, .15), (x, 1.75, q), 'paint_white', 0)
    m.bb((a, -.09, z-.05), (b, .07, z+.05), 'paint_white', 0); m.bb((a, 1.72, z-.025), (b, 1.77, z+.025), 'paint_white', 0)
    for x in (a, b): m.bb((x-.05, -.09, z), (x+.05, .07, 1.17), 'paint_white', 0); m.bb((x-.025, 1.72, z), (x+.025, 1.77, 1.17), 'paint_white', 0)
    m.done('X_shaft')
    m = M(); shaftglass(m); m.done('X_sglass')
    m = M(); wall(m, 'x', 1.10, 1.30, -1.95, 1.65, -.3, 3.2, [(-.55, .55, 0, 2.2)], 'concrete2'); m.bb((-.55, 0, 1.05), (.55, 2.2, 1.07), 'spandrel', 0); m.done('X_front'); save('t_esterno')
def shaftglass(m):
    a, b, z = SHX0-.10, SHX1+.10, SHZ-.10
    for (u, v) in ((.07, 1.72), (1.77, 3.41)):
        m.bb((a+.07, u, z-.006), (b-.07, v, z+.006), 'glass', 0)
        for x in (a, b): m.bb((x-.006, u, z+.07), (x+.006, v, 1.10), 'glass', 0)

# ================================================================= tetto, sala macchina, base
def cima():
    start(); a, b, z = SHX0-.10, SHX1+.10, SHZ-.10
    m = M(); slab(m, YR-.30, YR, [(X0, X1, 1.3, 7.0), (X0, -3.1, 7.0, Z1), (3.1, X1, 7.0, Z1), (-3.1, 3.1, 12.7, Z1), (-.25, 3.1, 7.0, 12.7)], 'screed'); slab(m, YR-.30, YR, [(SX0, SX1, 7.0, 8.3)], 'stone'); m.done('roof')
    m = M(); wall(m, 'x', 7.0, 7.2, -3.1, -.25, YR, YR+2.7, [(-2.3, -1.0, YR, YR+2.2)], 'render'); m.bb((-3.1, YR, 12.5), (-.25, YR+2.7, 12.7), 'render', 0); m.bb((-3.1, YR-.3, 7.2), (-2.9, YR+2.7, 12.5), 'render', 0); m.bb((-.45, YR-.3, 7.2), (-.25, YR+2.7, 12.5), 'render', 0); m.bb((-3.2, YR+2.7, 6.9), (-.15, YR+2.9, 12.8), 'render', .004); m.done('hut')
    m = M(); m.tube([(-1.635, YR+.94, 8.32), (-.5, YR+.94, 8.32)], .021, 'wood', 12)
    for k in range(9): m.cyl(.008, .92, (-1.635+k*.14, YR+.46, 8.32), 'y', 'paint_black', 0, 8)
    m.done('hutrail')
    m = M()   # parapetti
    for (p, q) in (((X0-.1, 1.1), (-1.95, 1.3)), ((1.65, 1.1), (X1+.1, 1.3)), ((X0-.1, Z1), (X1+.1, Z1+.2)), ((X0-.1, 1.3), (X0+.1, Z1)), ((X1-.1, 1.3), (X1+.1, Z1))): m.bb((p[0], YR-.38, p[1]), (q[0], YR+1.05, q[1]), 'spandrel', 0); m.bb((p[0]-.03, YR+1.05, p[1]-.03), (q[0]+.03, YR+1.11, q[1]+.03), 'alu', .004)
    m.done('parapet')
    m = M()   # impianti sul tetto, traliccio
    for x, zz in ((-10, 16), (-7, 16), (-10, 19.5), (-7, 19.5), (8, 18)):
        m.box((2.2, 1.5, 2.2), (x, YR+.95, zz), 'paint_grey', .02); m.box((1.9, .2, 1.9), (x, YR+.1, zz), 'paint_dark'); m.ring(.72, .66, .12, (x, YR+1.74, zz), 'y', 'plastic_dgrey')
        for k in range(6): m.torus(.1+.1*k, .006, (x, YR+1.78, zz), 'y', 'plastic_black', 32, 5)
        for k in range(8): m.box((2.0, .03, .01), (x, YR+.45+k*.13, zz-1.105), 'plastic_dgrey', 0)
    m.tube([(-9, YR+.35, 14.7), (-3.2, YR+.35, 14.7)], .14, 'galv', 16); m.done('roofstuff')
    m = M(); mx, mz = 9.5, 11.0; H = 22
    for s in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)): m.tube([(mx+s[0], YR, mz+s[1]), (mx+s[0]*.25, YR+H, mz+s[1]*.25)], .035, 'paint_red', 8)
    for k in range(18):
        t0, t1 = k/18, (k+1)/18; h0, h1 = .5*(1-.75*t0), .5*(1-.75*t1)
        for (p, q) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))): m.tube([(mx+p[0]*h0, YR+H*t0, mz+p[1]*h0), (mx+q[0]*h1, YR+H*t1, mz+q[1]*h1)], .014, 'paint_white' if k % 6 < 3 else 'paint_red', 6)
    m.cyl(.03, 5, (mx, YR+H+2.5, mz), 'y', 'paint_white'); m.sphere(.14, (mx, YR+H+5, mz), 'lamp_mast'); m.done('mast')
    # sommita' del vano sotto la sala macchina
    m = M()
    for x in (a, b):
        for q in (z, 1.17): m.bb((x-.075, YR, q-.075), (x+.075, YM-.3, q+.075), 'paint_white', 0)
    m.bb((a, YR-.09, z-.05), (b, YR+.07, z+.05), 'paint_white', 0); m.done('NC_topframe')
    m = M(); m.bb((a+.07, YR+.07, z-.006), (b-.07, YM-.3, z+.006), 'glass', 0)
    for x in (a, b): m.bb((x-.006, YR+.07, z+.07), (x+.006, YM-.3, 1.10), 'glass', 0)
    m.done('glass_top'); m = M(); m.bb((-1.95, YR-.3, 1.10), (1.65, YM-.3, 1.30), 'concrete2', 0); m.done('topfront')
    # --- sala macchina (tutto quello che vola via comincia per MR_)
    m = M(); HO = [(-.10, .10, .0, .30), (CWX-.10, CWX+.10, -.02, .32), (1.22, 1.34, -.62, -.18)]
    grid(m, (-2.4, 3.0), (-1.9, 4.8), HO, YM-.3, YM, 'paint_floor')
    for h in HO:
        for p, q in (((h[0]-.02, h[2]-.02), (h[1]+.02, h[2])), ((h[0]-.02, h[3]), (h[1]+.02, h[3]+.02)), ((h[0]-.02, h[2]), (h[0], h[3])), ((h[1], h[2]), (h[1]+.02, h[3]))): m.bb((p[0], YM, p[1]), (q[0], YM+.05, q[1]), 'paint_yellow', .002)
    m.done('MR_floor'); YT = YM+2.9
    m = M(); wall(m, 'x', 4.6, 4.8, -2.4, 3.0, YM, YT, [(.6, 1.5, YM, YM+2.1)], 'render'); wall(m, 'x', -1.9, -1.7, -2.4, 3.0, YM, YT, [(-1.4, 2.0, YM+1.0, YM+2.2)], 'render'); wall(m, 'z', -2.4, -2.2, -1.7, 4.6, YM, YT, [(.6, 3.4, YM+1.0, YM+2.2)], 'render'); wall(m, 'z', 2.8, 3.0, -1.7, 4.6, YM, YT, [], 'render'); m.done('MR_walls')
    m = M(); m.bb((-2.6, YT, -2.1), (3.2, YT+.22, 5.0), 'render', .004); m.done('MR_roof')
    m = M(); m.bb((-1.4, YM+1.0, -1.81), (2.0, YM+2.2, -1.79), 'glass', 0); m.bb((-2.31, YM+1.0, .6), (-2.29, YM+2.2, 3.4), 'glass', 0); m.done('MR_glass')
    m = M()
    for x in (-1.4, .3, 2.0): m.bb((x-.03, YM+1.0, -1.84), (x+.03, YM+2.2, -1.76), 'paint_dark', .002)
    for y in (1.0, 2.2): m.bb((-1.43, YM+y-.03, -1.84), (2.03, YM+y+.03, -1.76), 'paint_dark', .002); m.bb((-2.34, YM+y-.03, .57), (-2.26, YM+y+.03, 3.43), 'paint_dark', .002)
    for zz in (.6, 2.0, 3.4): m.bb((-2.34, YM+1.0, zz-.03), (-2.26, YM+2.2, zz+.03), 'paint_dark', .002)
    for x in (.6, 1.5): m.bb((x-.03, YM, 4.58), (x+.03, YM+2.13, 4.82), 'paint_black', .003)
    m.bb((.57, YM+2.1, 4.58), (1.53, YM+2.16, 4.82), 'paint_black', .003); m.done('NC_MR_frames')
    m = M(); m.bb((0, .01, -.02), (.88, 2.08, .02), 'paint_grey', .003); m.box((.12, .03, .06), (.78, 1.0, .03), 'chrome', .005); m.box((.12, .03, .06), (.78, 1.0, -.03), 'chrome', .005); m.box((.2, .2, .002), (.44, 1.55, .021), 'label_volt', 0); m.done('N_mrdoor', None, (.61, YM, 4.74))
    m = M(); c = M()   # pianerottolo e scala in acciaio
    m.bb((.2, YM-.06, 4.8), (1.9, YM, 5.9), 'plate', .002); c.bb((.2, YM-.06, 4.8), (1.9, YM, 5.9), 'render', 0); n = 11
    for k in range(n): zz = 8.5-.236*k; m.bb((.55, YR+2.0/n*(k+1)-.03, zz-.25), (1.55, YR+2.0/n*(k+1), zz), 'plate', .002)
    c.prism([(8.75, YR), (5.9, YM), (5.9, YM-.1), (8.75, YR-.1)], 1.0, (1.05, 0, 0), 'x', 'render')
    for x in (.53, 1.57): m.tube([(x, YR+.05, 8.6), (x, YM-.1, 5.9)], .05, 'paint_yellow', 8); m.tube([(x, YR, 8.6), (x, YR+1.05, 8.6), (x, YM+1.05, 5.9)], .021, 'paint_yellow', 12); m.cyl(.018, 1.05, (x, YM+.52, 5.9), 'y', 'paint_yellow'); c.bb((x-.02, YR, 5.9), (x+.02, YM+1, 8.6), 'render', 0)
    for (p, q) in (((.2, 5.9), (.53, 5.9)), ((1.57, 5.9), (1.9, 5.9)), ((.2, 4.8), (.2, 5.9)), ((1.9, 4.8), (1.9, 5.9))): m.tube([(p[0], YM+1.05, p[1]), (q[0], YM+1.05, q[1])], .021, 'paint_yellow', 12); m.tube([(p[0], YM+.55, p[1]), (q[0], YM+.55, q[1])], .012, 'paint_yellow', 8); m.cyl(.018, 1.05, (p[0], YM+.52, p[1]), 'y', 'paint_yellow'); c.bb((min(p[0], q[0])-.02, YM, min(p[1], q[1])-.02), (max(p[0], q[0])+.02, YM+1.05, max(p[1], q[1])+.02), 'render', 0)
    for x in (.25, 1.85): m.cyl(.05, 2.0, (x, YR+.95, 5.8), 'y', 'paint_yellow')
    for x in (-2.2, 2.8): m.box((.2, 1.72, .2), (x, YR+.86, 4.6), 'render')
    m.done('mrstair'); c.done('COL_mrstair')
    # --- base: fossa, piazza, ingresso
    m = M(); m.bb((a-.2, YB-.25, z-.2), (b+.2, YB, 1.3), 'concrete2', 0); m.bb((a-.2, YB, z-.2), (a+.08, -.02, 1.3), 'concrete2', 0); m.bb((b-.08, YB, z-.2), (b+.2, -.02, 1.3), 'concrete2', 0); m.bb((a, YB, z-.2), (b, -.02, z+.08), 'concrete2', 0); m.bb((a, YB, 1.10), (b, -.3, 1.3), 'concrete2', 0); m.done('pit')
    g = [(-60, a-.2, -34, 1.2), (b+.2, 60, -34, 1.2), (a-.2, b+.2, -34, z-.2), (-60, X0-.02, 1.2, 60), (X1+.02, 60, 1.2, 60), (X0-.02, X1+.02, Z1+.02, 60)]
    m = M(); slab(m, -.35, -.02, g, 'paving'); m.done('ground_plaza')
    e0, e1 = DOOR; m = M()
    for x in (e0+.03, e1-.03): m.bb((x-.03, 0, 1.12), (x+.03, 2.95, 1.24), 'alu', .003)
    m.bb((e0, 2.42, 1.12), (e1, 2.50, 1.24), 'alu', .003); m.bb((e0, -.02, 1.0), (e1, .004, 1.32), 'alu', .002); m.done('NC_entry')
    m = M(); m.bb((e0+.06, 2.5, 1.2), (e1-.06, 2.95, 1.212), 'glass', 0); m.done('glass_entry')
    m = M(); w = e1-e0-.13; m.bb((0, .02, -.006), (-w, 2.40, .006), 'glass', 0); m.bb((0, 0, -.02), (-w, .09, .02), 'alu', .002); m.bb((0, 2.36, -.02), (-w, 2.41, .02), 'alu', .002)
    for s in (-1, 1): m.cyl(.015, .9, (-w+.09, 1.1, s*.05), 'y', 'chrome')
    m.done('N_entrydoor', None, (e1-.065, 0, 1.18))
    m = M(); m.bb((e0-1.2, 3.02, -1.6), (e1+1.2, 3.16, 1.14), 'paint_dark', .01); m.box((e1-e0+1.9, .02, 2.2), ((e0+e1)/2, 3.01, -.3), 'wood', 0); m.done('NC_canopy')
    m = M()   # aiuole e panchine
    for x, zz, w, d in ((-9, -7, 8, 2.4), (-9, -14, 8, 2.4), (12.5, -9, 5, 2.4), (12.5, -16, 5, 2.4)): m.bb((x-w/2, -.02, zz-d/2), (x+w/2, .42, zz+d/2), 'stone', .01); m.bb((x-w/2+.2, .42, zz-d/2+.2), (x+w/2-.2, .47, zz+d/2-.2), 'grass', 0); m.box((w*.6, .06, .5), (x, .45, zz+d/2+.55), 'wood', .01); m.box((.1, .45, .45), (x-w*.25, .21, zz+d/2+.55), 'steel'); m.box((.1, .45, .45), (x+w*.25, .21, zz+d/2+.55), 'steel')
    m.done('planters')
    for i, (px, pz) in enumerate(((-4, -12), (7.5, -12), (-4, -24), (7.5, -24))): m = M(); m.cyl(.07, 5, (px, 2.5, pz), 'y', 'paint_dark', .01, r2=.045); m.box((.18, .06, .9), (px, 5.02, pz+.3), 'paint_dark', .01); m.done('NC_lamp%d' % i)
    save('t_cima')

# ================================================================= porte di piano in vetro
def leaf(m, s, w, h, inner):
    """anta: telaio in acciaio e vetro"""
    z = .014; m.bb((0, .006, -z), (s*.045, h-.09, z), B, .003); m.bb((s*(w-.045), .006, -z), (s*w, h-.09, z), B, .003); m.bb((s*.045, .006, -z), (s*(w-.045), .11, z), B, .003); m.bb((s*.045, h-.17, -z), (s*(w-.045), h-.09, z), B, .003)
    m.bb((s*.045, .11, -.005), (s*(w-.045), h-.17, .005), 'glass', 0); m.bb((s*.02, h-.09, -.008), (s*(w-.02), h+.02, .008), 'galv', .002); m.bb((0, .006, -.016), (s*.004, h-.09, .016), 'rubber', 0)
    for x in (.12, w-.12): m.cyl(.032, .014, (s*x, h+.005, inner*.014), 'z', 'plastic_black', .002); m.cyl(.01, .03, (s*x, h+.005, inner*.014), 'z', 'steel')
def porte():
    start(); O = .55; H = 2.2; W = 1.20
    m = M(); m.bb((-W, -.035, 1.015), (W, -.002, 1.10), 'alu', .002)
    for z in (1.055, 1.065): m.bb((-W, -.0025, z-.004), (W, -.0005, z+.002), 'plastic_black', 0)
    m.bb((-.67, -.02, 1.10), (.67, 0, 1.33), 'marble', .001)
    for s in (-1, 1): m.bb((s*O, 0, 1.085), (s*.67, H+.12, 1.325), B, .003)
    m.bb((-.67, H, 1.085), (.67, H+.12, 1.325), B, .003); m.done('frame')
    y = H+.12; m = M(); m.bb((-W, y-.03, 1.085), (W, y+.27, 1.092), 'galv', .001); m.bb((-W, y+.055, 1.05), (W, y+.065, 1.085), 'steel', .002); m.bb((-W, y-.02, 1.055), (W, y-.01, 1.085), 'steel', .002)
    for s in (-1, 1): m.cyl(.035, .012, (s*1.10, y+.18, 1.07), 'z', 'plastic_black')
    m.bb((-1.1, y+.213, 1.068), (1.1, y+.216, 1.072), 'rope', 0); m.bb((-1.1, y+.144, 1.068), (1.1, y+.147, 1.072), 'rope', 0); m.done('header')
    for n, s in (('L', -1), ('R', 1)):
        m = M(); leaf(m, s, .57, 2.31, -1)
        if s > 0: m.ring(.012, .006, .004, (.3, 2.18, .015), 'z', 'chrome', .001, 24); m.prism([(.005*math.cos(a), .005*math.sin(a)) for a in (1.57, 3.66, 5.76)], .006, (.3, 2.18, .014), 'z', 'steel')
        m.done('P__LDOOR#___'+n, None, (0, 0, 1.06))
    m = M(); m.box((.10, .05, .02), (0, 0, 0), 'steel', .003); m.box((.03, .08, .015), (.045, -.02, -.004), 'steel', .003); m.cyl(.018, .02, (-.03, -.02, -.018), 'z', 'rubber'); m.cyl(.018, .02, (.0, -.05, -.018), 'z', 'rubber'); m.done('P__LOCK#', None, (.10, y+.10, 1.045))
    m = M(); m.box((.06, .035, .03), (0, 0, 0), 'plastic_grey', .003); m.box((.02, .012, .012), (.03, -.012, 0), 'copper', .001); m.done('P__KV#C', None, (-.02, y+.12, 1.045))
    m = M(); m.bb((-.015, 0, -.015), (.015, 1.6, .015), 'galv', .002); m.cyl(.011, .3, (0, .9, -.018), 'y', 'iron', .003); m.done('P__DW#', None, (-1.17, .7, 1.06))
    m = M(); m.box((.30, .13, .03), (0, 0, 0), B, .004); m.box((.26, .10, .004), (0, 0, .015), 'glass_black', .001); m.done('hdisp', None, (0, 2.56, 1.31)); empty('mk_disp', (0, 2.56, 1.329))
    CX, CY, CZ = .92, 1.10, 1.314
    m = M(); m.box((.10, .26, .006), (0, 0, 0), B, .0025); m.box((.06, .03, .003), (0, .085, .003), 'glass_black', .001); m.box((.05, .012, .001), (0, -.095, .0035), 'plastic_black', 0)
    for q in (-.12, .12): m.screw((0, q, .003), 'z', .006)
    m.done('P__LCOV#', None, (CX, CY, CZ))
    for n, q in (('BU', .03), ('BD', -.03)): m = M(); m.ring(.0215, .0175, .006, (0, 0, 0), 'z', 'chrome', .001, 32); m.cyl(.0165, .010, (0, 0, .002), 'z', 'button', .002, 32); m.done('P__%s#' % n, None, (CX, CY+q, CZ+.005))
    m = M(); m.box((.075, .17, .003), (0, 0, 0), 'pcb', 0); m.box((.02, .02, .006), (.01, 0, .004), 'plastic_black', .0005); m.box((.05, .014, .014), (0, -.07, .008), 'plastic_green', .001)
    for k in range(5): m.box((.005, .009, .004), (-.025+k*.011, .05, .003), 'plastic_black', 0)
    m.done('P__LOP#', None, (CX, CY, CZ-.040)); m = M(); m.bb((CX-.048, CY-.128, CZ-.056), (CX+.048, CY+.128, CZ-.054), 'plastic_grey', 0)
    for s in (-1, 1): m.bb((CX+s*.048, CY-.128, CZ-.056), (CX+s*.046, CY+.128, CZ-.006), 'plastic_grey', 0); m.bb((CX-.048, CY+s*.128, CZ-.056), (CX+.048, CY+s*.126, CZ-.006), 'plastic_grey', 0)
    m.done('lop_box'); J = .50   # la scatola di derivazione sta sul montante d'angolo destro
    m = M(); m.bb((.942+J, 1.22, .66), (.948+J, 1.48, .94), 'plastic_grey', 0); m.bb((.948+J, 0, .56), (.956+J, 3.5, .98), 'galv', 0)
    for z in (.66, .94): m.bb((.89+J, 1.22, z-.002), (.948+J, 1.48, z+.002), 'plastic_grey', .001)
    for q in (1.22, 1.48): m.bb((.89+J, q-.002, .66), (.948+J, q+.002, .94), 'plastic_grey', .001)
    m.cyl(.02, 3.5, (.93+J, 1.75, .60), 'y', 'plastic_grey', 0, 16); m.cyl(.011, .06, (.93+J, 1.35, .63), 'z', 'plastic_grey'); m.done('jbox')
    m = M(); m.bb((-.006, 0, -.143), (0, .264, .143), 'plastic_grey', .002)
    for q in (.02, .244):
        for z in (-.125, .125): m.screw((-.006, q, z), 'x', .008, sgn=-1)
    m.box((.001, .06, .1), (-.0065, .15, 0), 'label_warn', 0); m.done('P__JBOX#', None, (.888+J, 1.218, .80)); empty('mk_jbox', (.940+J, 1.35, .80))
    m = M(); m.box((.014, .20, .03), (0, 0, 0), 'magnet', .003); m.done('P__MAG#', None, (1.115, 2.75, -.45))
    m = M(); m.bb((1.122, 2.33, -.465), (1.126, 3.17, -.435), 'galv', .001)
    for q in (2.4, 3.1): m.bb((1.124, q-.02, -.46), (1.47, q+.02, -.456), 'galv', .001)
    m.done('magbr')
    m = M(); m.cyl(.07, .03, (0, 0, 0), 'z', 'plastic_grey', .006); m.lathe([(0, -.075), (.03, -.07), (.052, -.045), (.058, -.015), (0, -.015)], (0, 0, 0), 'z', 'lamp_shaft', 28); m.done('P__SLAMP#', None, (1.05, 3.05, 1.085))
    m = M(); shaftglass(m); m.done('P__VG#'); save('t_porte')

# ================================================================= vano
def vano():
    start()
    def rail(m, x, z, s, head, base, th, y0, y1): m.bb((x, y0, z-base/2), (x+s*.010, y1, z+base/2), 'steelworn', 0); m.bb((x-s*head, y0, z-th/2), (x, y1, z+th/2), 'steel', 0)
    for i, s in enumerate((-1, 1)):
        m = M(); rail(m, s*1.235, .15, s, .062, .09, .016, YB+.02, 180.1)
        m.done('P__RAILS'+('' if i == 0 else '___2'))
    m = M()   # staffe: a ogni piano, su traverse fra i montanti
    for k in range(N+1):
        y = k*P-.02
        for s, xe in ((-1, SHX0-.05), (1, SHX1+.05)):
            if s < 0: m.bb((-1.235, y-.04, .10), (-1.30, y+.04, .20), 'galv', 0); m.bb((-1.30, y-.05, -1.6), (-1.36, y+.05, 1.1), 'paint_white', 0)
            else: m.bb((1.235, y-.04, .10), (xe, y+.04, .20), 'galv', 0)
        for z in (-.66, .86): m.bb((CWX-.03, y-.03, z-.02), (SHX0-.05, y+.03, z+.02), 'galv', 0)
    m.done('brackets'); m = M()
    for z, s in ((-.66, -1), (.86, 1)): m.bb((CWX-.03, YB+.02, z), (CWX+.03, 180.1, z+s*.008), 'steelworn', 0); m.bb((CWX-.006, YB+.02, z-s*.05), (CWX+.006, 180.1, z), 'steel', 0)
    m.done('cwrails')
    # contrappeso
    m = M()
    for s in (-1, 1): m.bb((CWX-.06, -.35, CWZ+s*.64), (CWX+.06, 3.05, CWZ+s*.68), 'paint_black', .003); m.box((.07, .12, .05), (CWX, 3.0, CWZ+s*.70), 'plastic_red', .003); m.box((.07, .12, .05), (CWX, -.28, CWZ+s*.70), 'plastic_red', .003)
    m.bb((CWX-.06, 2.93, CWZ-.68), (CWX+.06, 3.05, CWZ+.68), 'paint_black', .003); m.bb((CWX-.06, -.37, CWZ-.68), (CWX+.06, -.25, CWZ+.68), 'paint_black', .003); m.box((.14, .03, .3), (CWX, -.385, CWZ), 'steel')
    for k in range(8): z = .15-.077+.022*k; m.cyl(.008, .14, (CWX, 3.11, z), 'y', 'steel', .002, 12); m.cyl(.0105, .06, (CWX, 3.19, z), 'y', 'steel', .002, 12, r2=.007)
    m.done('P__CWT'); m = M(); m.box((.15, .080, 1.26), (0, 0, 0), 'iron', .005); m.done('cw_block', None, (CWX, 0, CWZ))
    # ammortizzatori a olio: corpo fisso e stelo mobile
    for i, x in enumerate((-.47, .47)):
        m = M(); m.box((.30, .04, .30), (0, .02, 0), 'paint_black', .004); m.cyl(.095, 1.30, (0, .69, 0), 'y', 'paint_yellow', .01, 36); m.cyl(.11, .05, (0, 1.36, 0), 'y', 'paint_yellow', .008, 36); m.cyl(.03, .5, (.14, .5, 0), 'y', 'paint_yellow', .01, 20); m.box((.05, .04, .05), (.12, .74, 0), 'paint_yellow'); m.done('P__BUFC%d' % i, None, (x, YB, .15))
        m = M(); m.cyl(.05, 1.75, (0, .28, 0), 'y', 'chrome', .004, 32); m.cyl(.09, .03, (0, 1.17, 0), 'y', 'rubber', .006, 32); m.done('buf_pl%d' % i, None, (x, YB+1.36, .15))
    m = M(); m.box((.24, .04, .30), (0, .02, 0), 'paint_black', .004); m.cyl(.085, 1.30, (0, .69, 0), 'y', 'paint_yellow', .01, 36); m.cyl(.10, .05, (0, 1.36, 0), 'y', 'paint_yellow', .008, 36); m.done('P__BUFW', None, (CWX, YB, CWZ))
    m = M(); m.cyl(.045, 1.7, (0, .28, 0), 'y', 'chrome', .004, 32); m.cyl(.08, .03, (0, 1.14, 0), 'y', 'rubber', .006, 32); m.done('buf_pl2', None, (CWX, YB+1.36, CWZ))
    m = M(); m.box((.05, .08, .04), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.004, .06, (0, .05, 0), 'y', 'steel'); m.done('P__KP', None, (.64, YB+1.25, .15)); m = M(); m.bb((.625, YB, .135), (.655, YB+1.21, .165), 'galv'); m.done('kp_post')
    p = [(.02, -.02), (.035, -.02), (.04, -.008), (.115, -.008), (.125, -.016), (.152, -.016), (.143, 0), (.152, .016), (.125, .016), (.115, .008), (.04, .008), (.035, .02), (.02, .02)]
    m = M(); m.lathe(p, (0, 0, 0), 'x', 'paint_yellow', 48); m.done('gtens_wheel', None, (1.28, YB+.42, -.40))
    m = M(); m.box((.10, .16, .22), (0, -.17, 0), 'iron', .008); m.bb((-.03, -.12, -.02), (-.024, .03, .02), 'paint_black'); m.bb((.024, -.12, -.02), (.03, .03, .02), 'paint_black'); m.cyl(.01, .08, (0, 0, 0), 'x', 'steel'); m.done('P__GTENS', None, (1.28, YB+.42, -.40))
    m = M(); m.box((.04, .07, .05), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.005, .05, (-.03, .02, 0), 'x', 'steel'); m.done('P__KSSBV', None, (1.38, YB+.50, -.22))
    # tenditore delle funi di compensazione: ruota guidata
    m = M(); R = .50; m.lathe([(.05, -.05), (.08, -.05), (.09, -.015), (R-.08, -.012), (R-.07, -.09), (R+.01, -.09), (R-.01, -.07), (R-.01, .07), (R+.01, .09), (R-.07, .09), (R-.08, .012), (.09, .015), (.08, .05), (.05, .05), (.05, -.05)], (0, 0, 0), 'z', 'paint_yellow', 64); m.done('cwheel', None, (-1.02, YB+.66, .55))
    m = M()
    for s in (-1, 1): m.bb((-.04, -.60, s*.12-.006), (.04, .10, s*.12+.006), 'paint_black', .002)
    m.cyl(.03, .30, (0, 0, 0), 'z', 'steel'); m.box((.5, .16, .30), (0, -.56, 0), 'iron', .01); m.done('P__CTENS', None, (-1.02, YB+.66, .55))
    m = M(); m.box((.10, .10, .05), (0, 0, 0), 'plastic_yellow', .006); m.cyl(.014, .02, (0, 0, -.03), 'z', 'plastic_red'); m.lathe([(0, -.062), (.014, -.061), (.023, -.054), (.024, -.044), (.012, -.040), (0, -.04)], (0, 0, 0), 'z', 'plastic_red', 32); m.done('P__JHSG', None, (.95, .95, 1.07))
    m = M()   # scaletta di fossa
    for z in (.30, .58): m.bb((1.36, YB, z-.015), (1.39, 1.0, z+.015), 'galv', .003)
    for k in range(16): m.cyl(.011, .28, (1.375, YB+.2+k*.25, .44), 'z', 'galv', .002, 12)
    m.done('ladder')
    def lim(n, y, z, col='plastic_yellow'):
        m = M(); m.box((.05, .09, .045), (0, 0, 0), col, .005); m.box((.012, .07, .012), (-.045, .03, 0), 'steel', .002, rot(0, 0, 25)); m.cyl(.012, .012, (-.062, .062, 0), 'z', 'rubber', .001, 20); m.bb((.025, -.02, -.015), (.12, .02, .015), 'galv'); m.done(n, None, (1.36, y, z))
    lim('P__KNEU', 2.05, -.95); lim('P__KNEO', 177.6, -.95); lim('P__KSU', 15.4, -.95, 'plastic_blue'); lim('P__KSO', 164.4, -.95, 'plastic_blue')
    m = M(); m.cyl(.07, .03, (0, 0, 0), 'z', 'plastic_grey', .006); m.lathe([(0, -.075), (.03, -.07), (.052, -.045), (.058, -.015), (0, -.015)], (0, 0, 0), 'z', 'lamp_shaft', 28); m.done('P__SLAMP0', None, (1.05, -.65, 1.085))
    m = M(); m.bb((1.30, YB+.2, -1.12), (1.303, 180, -1.10), 'tape_code', 0); m.done('P__TAPE'); save('t_vano')

# ================================================================= cabina panoramica
def cabina():
    start(); X, Z0, Z1, H = 1.0, -.95, .86, 2.40; O = .55
    m = M(); m.bb((-X-.045, -.08, Z0-.045), (X+.045, -.004, .90), 'paint_grey'); m.bb((-X, -.004, Z0), (X, 0, Z1), 'stone', 0)
    for x in (-.7, 0, .7): m.box((.06, .06, 1.75), (x, -.11, -.04), 'galv')
    m.done('S_floor')
    m = M()   # struttura: montanti e fasce in acciaio, il resto e' vetro
    for s in (-1, 1):
        for z in (Z0-.02, .32): m.bb((s*(X+.0), 0, z-.025), (s*(X+.045), H+.02, z+.025), B, .003)
        m.bb((s*X, 0, Z0), (s*(X+.04), .12, .34), B, .002); m.bb((s*X, H-.10, Z0), (s*(X+.04), H+.02, .34), B, .002)
    m.bb((-X, 0, Z0-.04), (X, .12, Z0), B, .002); m.bb((-X, H-.10, Z0-.04), (X, H+.02, Z0), B, .002); m.done('S_frame')
    for i, (a, c) in enumerate((((-X+.0, .12, Z0-.026), (X, H-.10, Z0-.014)), ((-X-.026, .12, Z0+.005), (-X-.014, H-.10, .295)), ((X+.014, .12, Z0+.005), (X+.026, H-.10, .295)))): m = M(); m.bb(a, c, 'glass_car', 0); m.done('P__CG%d' % i)
    m = M(); m.bb((-X-.012, .10, .345), (-X, H-.02, Z1), B, .0025); m.bb((-X-.045, 0, .34), (-X-.013, H+.02, .90), 'galv', .001); m.done('S_wallL')
    m = M(); z0, z1 = .41, .75; m.bb((X, .10, .345), (X+.012, H-.02, z0), B, .002); m.bb((X, .10, z1), (X+.012, H-.02, Z1), B, .002); m.bb((X, .10, z0), (X+.012, .66, z1), B); m.bb((X, 1.94, z0), (X+.012, H-.02, z1), B)
    m.bb((X+.066, .60, z0), (X+.070, 2.0, z1), 'galv', 0); m.bb((X, .64, z0-.004), (X+.07, 1.96, z0), 'galv', 0); m.bb((X, .64, z1), (X+.07, 1.96, z1+.004), 'galv', 0); m.bb((X, .655, z0), (X+.07, .66, z1), 'galv', 0); m.bb((X, 1.94, z0), (X+.07, 1.945, z1), 'galv', 0); m.done('S_wallR')
    m = M()
    for s in (-1, 1): m.bb((s*O, 0, Z1), (s*(X+.045), H, .90), B, .003)
    m.bb((-X, 2.2, Z1), (X, H+.02, .90), B, .003); m.done('S_front')
    m = M(); y = .98   # corrimano su tre lati
    m.tube([(-X+.06, y, .30), (-X+.06, y, Z0+.12), (-X+.075, y, Z0+.075), (-X+.12, y, Z0+.06), (X-.12, y, Z0+.06), (X-.075, y, Z0+.075), (X-.06, y, Z0+.12), (X-.06, y, .30)], .018, 'chrome', 16)
    for s in (-1, 1):
        for z in (.30, -.60): m.cyl(.008, .07, (s*(X-.025), y, z), 'x', 'chrome')
        m.cyl(.008, .07, (s*.6, y, Z0+.025), 'z', 'chrome')
    m.done('handrail')
    m = M(); hx0, hx1, hz0, hz1 = -.90, -.42, -.90, -.42
    for a, c in (((-X, Z0), (X, hz0)), ((-X, hz1), (X, Z1)), ((-X, hz0), (hx0, hz1)), ((hx1, hz0), (X, hz1))): m.bb((a[0], H, a[1]), (c[0], H+.012, c[1]), 'plastic_white', .001); m.bb((a[0]-.044*(a[0] == -X), H+.02, a[1]-.044*(a[1] == Z0)), (c[0]+.044*(c[0] == X), H+.045, c[1]+.04*(c[1] == Z1)), 'plate', .001)
    for a, c in (((hx0-.004, hz0), (hx0, hz1)), ((hx1, hz0), (hx1+.004, hz1)), ((hx0, hz0-.004), (hx1, hz0)), ((hx0, hz1), (hx1, hz1+.004))): m.bb((a[0], H, a[1]), (c[0], H+.045, c[1]), 'galv', 0)
    m.done('S_roof')
    m = M(); w = .476; m.bb((0, -.012, 0), (w, 0, w), 'plastic_white', .001); m.bb((0, .02, 0), (w, .032, w), 'plate', .001); m.bb((.02, 0, .02), (w-.02, .02, w-.02), 'galv', 0); m.box((.09, .02, .02), (w-.07, -.02, w/2), 'chrome', .004); m.box((.09, .025, .02), (w-.07, .045, w/2), 'paint_yellow', .004); m.done('P__HATCH', None, (hx0+.002, H+.013, hz0+.002))
    for i, x in enumerate((-.45, .45)): m = M(); m.box((.62, .008, .80), (0, 0, 0), 'alu', .002); m.box((.58, .008, .76), (0, -.003, 0), 'lamp_car%d' % i, .002); m.done('P__LAMP%d' % i, None, (x, H-.002, .25))
    m = M(); m.cyl(.03, .008, (0, 0, 0), 'y', 'lamp_emerg', .002); m.done('emerg', None, (.45, H-.003, -.62))
    # bottoniera: 51 piani in griglia
    CP = (X-.004, 1.30, .58); m = M(); m.box((.008, 1.30, .335), (0, 0, 0), B, .003); m.box((.004, .12, .22), (-.004, .52, 0), 'glass_black', .002); m.box((.003, .05, .16), (-.005, -.46, 0), 'steel', .001)
    for y in (-.63, .63):
        for z in (-.15, .15): m.screw((-.004, y, z), 'x', .007, sgn=-1)
    for k in range(5):
        for j in range(9): m.cyl(.0025, .001, (-.0045, .40+k*.009, -.036+j*.009), 'x', 'plastic_black', 0, 8)
    m.done('P__CCOV', None, CP)
    def button(n, pos, face='button', r=.0165): m = M(); m.ring(r+.0035, r, .006, (0, 0, 0), 'x', 'chrome', .001, 24); m.cyl(r-.001, .010, (-.003, 0, 0), 'x', face, .002, 24); m.done(n, None, pos)
    for i in range(N): button('P__C%d' % i, (X-.012, 1.10+(i//6)*.047, .58+(i % 6-2.5)*.047))
    button('P__CDO', (X-.012, 1.02, .62)); button('P__CDC', (X-.012, 1.02, .54)); button('P__CAL', (X-.012, .96, .58), 'button_yellow')
    m = M(); m.box((.003, .62, .26), (0, 0, 0), 'pcb', 0); m.box((.012, .03, .03), (-.007, -.18, .01), 'plastic_black', .001); m.box((.016, .03, .12), (-.008, -.27, 0), 'plastic_green', .002)
    for k in range(9): m.box((.008, .012, .006), (-.005, .22-.04*k, -.11), 'plastic_black', .0005); m.cyl(.005, .012, (-.007, -.22, -.10+.022*k), 'x', 'alu', .001, 14)
    m.done('P__COP', None, (X+.058, 1.26, .58))
    # porte e soglia
    m = M(); m.bb((-1.16, -.03, .902), (1.16, -.002, .985), 'alu', .002)
    for z in (.925, .935): m.bb((-1.16, -.0025, z-.004), (1.16, -.0005, z+.002), 'plastic_black', 0)
    m.bb((-.60, -.62, .97), (.60, -.03, .974), 'galv', .001); m.done('S_sill')
    for n, s in (('L', -1), ('R', 1)): m = M(); leaf(m, s, .57, 2.31, 1); m.done('P__CDOOR___'+n, None, (0, 0, .93))
    # arcata
    m = M(); q = 1.09
    for s in (-1, 1):
        m.bb((s*q, -.30, .10), (s*(q+.010), 3.0, .20), 'paint_yellow'); m.bb((s*q, -.30, .10), (s*(q+.045), 3.0, .108), 'paint_yellow'); m.bb((s*q, -.30, .192), (s*(q+.045), 3.0, .20), 'paint_yellow')
        for y in (-.1, 2.6): m.bolt((s*q, y, .15), 'x', .011, sgn=-s)
    for z in (.05, .25): m.bb((-1.14, 2.84, z-.02), (1.14, 3.0, z+.02), 'paint_yellow', .004); m.bb((-1.14, -.32, z-.02), (1.14, -.14, z+.02), 'paint_yellow', .004)
    m.box((.24, .025, .30), (0, 3.012, .15), 'steel', .003); m.box((.30, .025, .24), (0, -.335, .15), 'steel', .003); m.bb((1.12, 2.55, -.97), (1.29, 2.58, -.93), 'galv', .001); m.bb((1.27, 2.0, -.975), (1.29, 3.0, -.925), 'galv', .002); m.bb((1.02, 2.445, -.97), (1.15, 2.58, -.93), 'galv', .001); m.done('S_sling')
    m = M()
    for k in range(8):
        z = .15-.077+.022*k; m.cyl(.008, .16, (0, 3.08, z), 'y', 'steel', .002, 12); m.cyl(.0105, .06, (0, 3.18, z), 'y', 'steel', .002, 12, r2=.007)
        m.tube([(.011*math.cos(2*math.pi*j/7), 2.90+.07*j/49, z+.0095*math.sin(2*math.pi*j/7)) for j in range(50)], .0020, 'steel', 5)
    m.done('hitch'); k = 1
    for s in (-1, 1):
        for y in (3.04, -.36):
            m = M(); u = 1 if y > 0 else -1; m.box((.09, .03, .13), (0, -.015*u, 0), 'paint_black', .003); m.bb((0, 0, -.045), (s*.075, .09*u, -.012), 'paint_black', .003); m.bb((0, 0, .012), (s*.075, .09*u, .045), 'paint_black', .003); m.bb((s*.02, .005*u, -.012), (s*.075, .085*u, .012), 'plastic_red', .001)
            m.done('P__SHOES' + ('' if k == 1 else '___%d' % k), None, (s*1.125, y, .15)); k += 1
    for i, s in enumerate((-1, 1)):
        m = M(); m.box((.10, .18, .05), (0, 0, -.045), 'paint_red', .004); m.box((.10, .18, .05), (0, 0, .045), 'paint_red', .004); m.prism([(.010, -.07), (.022, -.07), (.018, .07), (.010, .07)], .06, (s*.02, 0, 0), 'x', 'steel', .001); m.prism([(-.010, -.07), (-.022, -.07), (-.018, .07), (-.010, .07)], .06, (s*.02, 0, 0), 'x', 'steel', .001); m.done('P__SG%d' % i, None, (s*1.16, -.21, .15))
    # leveraggio verso la fune del limitatore (x 1.28, z -.25)
    m = M(); m.bb((1.10, 2.60, -.02), (1.30, 2.625, .02), 'paint_red', .003); m.bb((1.265, 2.60, -.27), (1.295, 2.625, .02), 'paint_red', .003); m.box((.05, .05, .05), (1.28, 2.612, -.25), 'paint_red', .003); m.cyl(.008, 2.8, (1.115, 1.22, .02), 'y', 'steel', .001, 12); m.cyl(.012, 2.2, (0, 2.613, .02), 'x', 'steel', .002, 16); m.cyl(.008, 2.8, (-1.115, 1.22, .02), 'y', 'steel', .001, 12); m.done('P__SGL')
    # operatore porte
    y = 2.32; m = M(); m.bb((-1.16, y-.07, .906), (1.16, y+.22, .912), 'galv', .001); m.bb((-1.14, y+.015, .912), (1.14, y+.025, .955), 'steel', .002); m.bb((-1.14, y-.06, .912), (1.14, y-.05, .950), 'steel', .002)
    for s in (-1, 1): m.bb((s*.8, H+.04, .60), (s*.82, y+.18, .906), 'galv', .002); m.cyl(.045, .02, (s*1.04, y+.14, .935), 'z', 'alu', .002)
    m.done('S_header')
    m = M(); m.cyl(.055, .13, (0, 0, 0), 'z', 'paint_black', .006, 32); m.box((.05, .04, .06), (0, .06, -.02), 'plastic_black', .004); m.done('P__DMOT', None, (-1.04, y+.16, .835))
    m = M(); m.bb((-1.04, .043, -.006), (1.04, .046, .006), 'rubber', 0); m.bb((-1.04, -.046, -.006), (1.04, -.043, .006), 'rubber', 0); m.done('P__DBELT', None, (0, y+.14, .935))
    m = M(); m.box((.28, .13, .09), (0, 0, 0), 'paint_grey', .005); m.box((.2, .08, .002), (0, 0, -.046), 'plastic_white', 0); m.done('P__DOP', None, (.40, H+.12, .82))
    m = M(); m.box((.012, .26, .03), (-.03, 0, 0), 'steel', .002); m.box((.012, .26, .03), (.03, 0, 0), 'steel', .002); m.box((.09, .03, .012), (0, 0, -.016), 'steel', .002); m.done('P__SKATE', None, (.10, y-.0, .985))
    m = M(); m.box((.07, .035, .03), (0, 0, 0), 'plastic_grey', .003); m.box((.03, .012, .015), (0, -.022, 0), 'copper', .001); m.done('P__KTC', None, (0, y+.07, .93))
    for n, s in (('P__PHS', -1), ('P__PHS___2', 1)):
        m = M(); m.bb((-.012, 0, -.012), (.012, 2.05, .012), 'plastic_black', .003)
        if s < 0:
            for k in range(25): m.cyl(.004, .002, (.012, .06+k*.08, 0), 'x', 'glass_red', 0, 10)
        m.done(n, None, (s*.555, .05, .905))
    # apparecchi sul tetto
    RY = H+.045; m = M(); m.bb((-.23, 0, -.14), (.23, .004, .14), 'paint_grey')
    for a, c in (((-.23, 0, -.14), (-.227, .09, .14)), ((.227, 0, -.14), (.23, .09, .14)), ((-.23, 0, -.14), (.23, .09, -.137)), ((-.23, 0, .137), (.23, .09, .14))): m.bb(a, c, 'paint_grey', .001)
    m.done('xbox', None, (.42, RY, -.55)); m = M(); m.bb((-.235, 0, -.29), (.235, .012, 0), 'paint_grey', .003); m.box((.10, .001, .05), (0, .0125, -.14), 'label_warn', 0); m.done('P__XBOX', None, (.42, RY+.09, -.405)); empty('mk_xbox', (.42, RY+.006, -.55))
    m = M(); m.box((.34, .20, .09), (0, 0, 0), 'paint_yellow', .008); m.box((.32, .18, .002), (0, 0, .046), 'plastic_grey', .001); m.done('insp_box', None, (-.50, 3.14, .15))
    def knob(n, pos, kind):
        m = M(); m.ring(.022, .016, .008, (0, 0, .002), 'z', 'chrome', .001)
        if kind == 'sel': m.cyl(.016, .02, (0, 0, .008), 'z', 'plastic_black', .002); m.box((.008, .032, .014), (0, 0, .022), 'plastic_black', .002); m.box((.002, .012, .001), (0, .009, .0295), 'plastic_white', 0)
        elif kind == 'stop': m.cyl(.014, .02, (0, 0, .008), 'z', 'plastic_red'); m.lathe([(0, .034), (.014, .033), (.023, .026), (.024, .018), (.012, .016), (0, .016)], (0, 0, 0), 'z', 'plastic_red', 32)
        else: m.cyl(.0155, .014, (0, 0, .006), 'z', kind, .002)
        m.done(n, None, pos)
    knob('P__JREC', (-.61, 3.14, .197), 'sel'); knob('P__BRU', (-.54, 3.175, .197), 'plastic_white'); knob('P__BRD_', (-.54, 3.105, .197), 'plastic_black'); knob('P__JHC', (-.44, 3.14, .197), 'stop')
    m = M(); m.cyl(.11, .06, (0, .03, 0), 'y', 'plastic_grey', .008, 40)
    for k in range(5): m.torus(.02+.02*k, .002, (0, .062, 0), 'y', 'plastic_black', 32, 6)
    m.done('P__FAN', None, (-.62, RY, .52)); m = M(); m.box((.15, .10, .08), (0, .05, 0), 'plastic_black', .005); m.cyl(.006, .012, (-.05, .105, 0), 'y', 'copper'); m.cyl(.006, .012, (.05, .105, 0), 'y', 'steel'); m.box((.12, .05, .001), (0, .05, .041), 'label_warn', 0); m.done('P__BATT', None, (.72, RY, .40))
    m = M(); m.lathe([(0, .05), (.03, .045), (.055, .02), (.06, 0), (0, 0)], (0, 0, 0), 'y', 'paint_red', 32); m.done('bell', None, (.72, RY, .60)); m = M(); m.box((.05, .04, .05), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.008, .05, (0, -.03, 0), 'y', 'steel'); m.done('P__KL', None, (.25, 3.05, .15))
    m = M(); m.box((.05, .10, .035), (0, 0, 0), 'plastic_blue', .004); m.done('P__KSE', None, (1.06, 2.75, -.45)); m = M(); m.bb((1.02, 2.445, -.46), (1.045, 2.80, -.44), 'galv', .001); m.done('kse_arm')
    m = M(); m.box((.04, .08, .035), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.005, .04, (.02, .03, 0), 'x', 'steel'); m.done('P__KF', None, (1.04, 2.70, .06)); m = M(); m.bb((1.02, 2.445, .045), (1.03, 2.68, .075), 'galv', .001); m.done('kf_arm'); save('t_cabina')

# ================================================================= macchina gearless
def macchina():
    start(); g = 'paint_machine'; SX, SY, SZ, R = -.31, 1.02, .15, .31
    m = M()
    for z in (-.30, .60, 1.24):
        for x in (-1.72, .45): m.box((.26, .10, .22), (x, .05, z), 'concrete', .006); m.box((.18, .03, .16), (x, .115, z), 'rubber', .004)
        m.box((2.5, .012, .14), (-.62, .136, z), 'paint_black', .003); m.box((2.5, .012, .14), (-.62, .334, z), 'paint_black', .003); m.box((2.5, .19, .01), (-.62, .235, z), 'paint_black', .002)
    m.box((1.06, .03, .98), (SX, .355, .92), 'paint_black', .004); m.box((.44, .03, .24), (SX, .355, -.30), 'paint_black', .004)
    for z in (-.12, .42): m.box((.12, .40, .05), (-1.32, .36, z), 'paint_black', .005)
    for x in (-1.62, -1.02): m.box((.08, .06, .98), (x, .37, .14), 'paint_black', .004) if x > -1.1 else None
    m.done('frame')
    m = M(); m.prism([(-.24, .37), (.24, .37), (.24, .41), (.11, .46), (.11, SY), (.08, SY+.09), (0, SY+.12), (-.08, SY+.09), (-.11, SY), (-.11, .46), (-.24, .41)], .10, (SX, 0, -.28), 'z', g, .008); m.cyl(.085, .13, (SX, SY, -.28), 'z', g, .008); m.sphere(.008, (SX, SY+.125, -.28), 'brass')
    for x in (-.18, .18): m.bolt((SX+x, .41, -.28), 'y', .014)
    m.done('bearing')
    m = M(); m.cyl(.065, .98, (0, 0, 0), 'z', 'steel', .004, 36); m.cyl(.085, .05, (0, 0, -.22), 'z', 'steel', .004); m.done('P__SHAFT', None, (SX, SY, .20))
    w = .20; p = [(.066, -.06), (.10, -.06), (.11, -.02), (R-.07, -.014), (R-.06, -w/2), (R+.014, -w/2)]
    for k in range(8): c = -.077+.022*k; p += [(R+.014, c-.0085), (R-.004, c-.004), (R-.004, c+.004), (R+.014, c+.0085)]
    p += [(R+.014, w/2), (R-.06, w/2), (R-.07, .014), (.11, .02), (.10, .06), (.066, .06), (.066, -.06)]
    m = M(); m.lathe(p, (0, 0, 0), 'z', 'paint_yellow', 80)
    for k in range(6): a = math.pi*k/3; m.cyl(.032, .034, (.165*math.cos(a), .165*math.sin(a), 0), 'z', 'plastic_black', .002, 24); m.bolt((.082*math.cos(a+.5), .082*math.sin(a+.5), -.06), 'z', .010, sgn=-1)
    m.box((.05, .02, .002), (.27, 0, -w/2-.001), 'paint_red', 0); m.done('P__SHEAVE', None, (SX, SY, SZ))
    r = .20; m = M(); m.lathe([(.03, -.05), (.06, -.05), (.07, -.014), (r-.05, -.012), (r-.04, -.10), (r+.012, -.10), (r+.012, -.09), (r-.003, -.086), (r-.003, .086), (r+.012, .09), (r+.012, .10), (r-.04, .10), (r-.05, .012), (.07, .014), (.06, .05), (.03, .05), (.03, -.05)], (0, 0, 0), 'z', 'paint_yellow', 56); m.done('deflector', None, (-1.32, .36, SZ))
    m = M(); m.cyl(.03, .66, (-1.32, .36, SZ), 'z', 'steel'); m.done('deflector_axle')
    # freno a disco con due pinze
    BZ = .53; m = M(); m.cyl(.42, .028, (0, 0, 0), 'z', 'steelworn', .003, 72); m.cyl(.12, .10, (0, 0, 0), 'z', 'steel', .004)
    for k in range(10): a = 2*math.pi*k/10; m.cyl(.025, .032, (.27*math.cos(a), .27*math.sin(a), 0), 'z', 'plastic_black', 0, 20)
    m.done('drum', None, (SX, SY, BZ))
    for n, a in (('P__BRK', 28), ('P__BRK2', 152)):
        t = math.radians(a); q = rot(0, 0, a); m = M()
        for s in (-1, 1): m.box((.20, .22, .055), (0, 0, s*.052), 'paint_red', .008, q); m.box((.12, .14, .012), (-.01, 0, s*.021), 'plastic_brown', .002, q)
        o = q @ Vector((.10, 0, 0)); m.box((.05, .22, .16), (o.x, o.y, 0), 'paint_red', .008, q)
        for u in (-.07, .07):
            o = q @ Vector((.02, u, 0)); m.tube([(o.x+.018*math.cos(2*math.pi*j/10), o.y+.018*math.sin(2*math.pi*j/10), -.085-.05*j/60) for j in range(61)], .0036, 'steel', 7); m.cyl(.024, .006, (o.x, o.y, -.139), 'z', 'steel'); m.cyl(.011, .02, (o.x, o.y, -.15), 'z', 'brass', .001, 6)
        m.done(n, None, (SX+.40*math.cos(t), SY+.40*math.sin(t), BZ))
    m = M(); m.box((.24, .11, .13), (0, 0, 0), 'paint_black', .012)
    for k in range(7): m.box((.006, .118, .138), (-.09+k*.03, 0, 0), 'paint_black', .002)
    m.cyl(.03, .34, (0, 0, 0), 'x', 'steel', .004); m.done('P__BCOIL', None, (SX, SY+.52, BZ))
    m = M(); m.box((.06, .16, .10), (SX, SY+.42, BZ), g, .006) if False else m.box((.05, .5, .06), (SX+.0, SY+.52, BZ+.12), g, .005); m.done('brake_base')
    m = M(); m.cyl(.014, .04, (0, 0, 0), 'z', 'steel'); m.box((.022, .30, .014), (0, .15, 0), 'paint_red', .003); m.cyl(.016, .12, (0, .34, 0), 'y', 'plastic_red', .006); m.done('P__BLEV', None, (SX+.05, SY+.57, BZ-.075))
    m = M(); m.box((.03, .045, .025), (0, 0, 0), 'plastic_grey', .003); m.cyl(.004, .03, (-.02, .008, 0), 'x', 'steel'); m.done('P__KB', None, (SX+.18, SY+.50, BZ+.02))
    # motore: statore largo e corto, alettato
    MZ, L = .98, .62; m = M(); m.cyl(.42, L, (0, 0, 0), 'z', 'paint_motor', .01, 72)
    for k in range(60):
        a = 2*math.pi*k/60
        if abs(a-1.5*math.pi) < .62: continue
        m.box((.045, .006, L-.08), (.44*math.cos(a), .44*math.sin(a), 0), 'paint_motor', .001, Matrix.Rotation(a, 4, 'Z'))
    for z in (-L/2, L/2): m.cyl(.47, .045, (0, 0, z), 'z', 'paint_motor', .010, 72)
    for k in range(12): a = 2*math.pi*k/12; m.bolt((.435*math.cos(a), .435*math.sin(a), L/2+.022), 'z', .012)
    m.cyl(.20, .05, (0, 0, L/2+.045), 'z', 'paint_motor', .01, 48)
    for s in (-1, 1): m.box((.16, .05, L-.06), (s*.36, -.625, 0), 'paint_motor', .008); m.box((.04, .34, L-.12), (s*.33, -.46, 0), 'paint_motor', .006)
    m.done('P__MOTOR', None, (SX, SY, MZ))
    m = M(); m.box((.24, .14, .30), (SX+.30, SY+.46, MZ), 'paint_motor', .010, rot(0, 0, -32)); m.done('motor_box'); m = M(); m.box((.003, .07, .13), (0, 0, 0), 'steel', .0005); m.done('nameplate', None, (SX+.486, SY-.02, MZ))
    m = M(); m.torus(.20, .015, (0, 0, 0), 'z', 'paint_yellow', 56, 14); m.cyl(.04, .05, (0, 0, 0), 'z', 'paint_yellow', .005); m.cyl(.022, .14, (0, 0, -.07), 'z', 'steel')
    for k in range(4): a = math.pi*k/2; m.cyl(.012, .17, (.11*math.cos(a), .11*math.sin(a), 0), 'x', 'paint_yellow', .002, 16, r=Matrix.Rotation(a, 4, 'Z'))
    m.cyl(.014, .07, (.20, 0, .045), 'z', 'plastic_black', .005); m.done('P__WHEEL', None, (SX, SY, MZ+L/2+.20))
    m = M(); m.cyl(.040, .06, (0, 0, 0), 'z', 'plastic_black', .004); m.cyl(.05, .01, (0, 0, .035), 'z', 'alu'); m.done('P__ENC', None, (SX, SY, -.39))
    m = M(); m.box((.03, .014, .03), (0, 0, 0), 'plastic_red', .002); m.done('P__KTHM', None, (SX+.30, SY+.565, MZ-.10))
    for i, (x, z) in enumerate(((-.40, MZ-.22), (.40, MZ-.22), (-.40, MZ+.22), (.40, MZ+.22))): m = M(); m.cyl(.032, .005, (0, 0, 0), 'y', 'steel'); m.cyl(.022, .018, (0, .012, 0), 'y', 'steel', .002, 6); m.cyl(.012, .036, (0, .028, 0), 'y', 'steelworn', .002, 16); m.done('P__BOLT%d' % i, None, (SX+x, .423, z))
    # freno di fune, sotto la puleggia
    m = M(); m.box((.05, .20, .26), (-.055, 0, 0), 'paint_red', .006); m.box((.05, .20, .26), (.055, 0, 0), 'paint_red', .006); m.box((.012, .16, .22), (-.024, 0, 0), 'plastic_brown', .002); m.box((.012, .16, .22), (.024, 0, 0), 'plastic_brown', .002)
    for z in (-.15, .15): m.cyl(.012, .20, (0, .05, z), 'x', 'steel'); m.cyl(.012, .20, (0, -.05, z), 'x', 'steel'); m.box((.17, .05, .02), (0, -.115, z), 'paint_black', .003)
    m.cyl(.05, .10, (.13, 0, 0), 'x', 'paint_black', .008, 32); m.done('P__RGRIP', None, (0, .24, .15))
    m = M(); m.box((.035, .06, .05), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.005, .03, (-.02, .02, 0), 'x', 'steel'); m.done('P__KRG', None, (.12, .40, .15))
    GX, GZ, GY = 1.28, -.40, .42; m = M(); m.box((.2, .015, .36), (GX, .0575, GZ), 'paint_black', .003)
    for x in (-.06, .06): m.prism([(-.15, .06), (.15, .06), (.05, GY+.05), (-.05, GY+.05)], .008, (GX+x, 0, GZ), 'x', 'paint_blue', .002)
    m.done('P__GOV___2')
    m = M(); p = [(.02, -.02), (.035, -.02), (.04, -.008), (.115, -.008), (.125, -.016), (.156, -.016), (.158, -.008), (.147, 0), (.158, .008), (.156, .016), (.125, .016), (.115, .008), (.04, .008), (.035, .02), (.02, .02)]
    m.lathe(p, (0, 0, 0), 'x', 'paint_yellow', 56); m.cyl(.014, .15, (0, 0, 0), 'x', 'steel')
    for s in (-1, 1): m.prism([(s*.03, .02), (s*.1, .05), (s*.115, 0), (s*.1, -.05), (s*.03, -.02)], .012, (-.02, 0, 0), 'x', 'steel', .002); m.cyl(.008, .02, (-.03, 0, s*.05), 'x', 'brass')
    m.done('P__GOV', None, (GX, GY, GZ)); m = M(); m.box((.035, .07, .05), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.006, .04, (0, .02, -.04), 'z', 'steel'); m.done('P__KBV', None, (GX-.09, GY+.12, GZ+.15))
    for i, z in enumerate((.1, 3.1)): m = M(); m.box((1.2, .04, .12), (0, 0, 0), 'plastic_grey', .01); m.box((1.14, .05, .09), (0, -.025, 0), 'lamp_mroom', .018); m.done('P__MLAMP%d' % i, None, (.6, 2.87, z))
    m = M(); m.box((.012, .08, .08), (0, 0, 0), 'plastic_white', .003); m.box((.012, .05, .03), (.007, 0, 0), 'plastic_white', .003, rot(0, 0, 6)); m.done('P__SWM', None, (-2.194, 1.15, 4.0)); save('t_macchina')

# ================================================================= alberi, auto, macerie
def arredi():
    import random; random.seed(3); start()
    for t in range(2):   # albero: tronco, rami e una chioma di lastrine con le foglie
        m = M(); m.bm.loops.layers.uv.new('UVMap'); m.cyl(.13, 2.5, (0, 1.25, 0), 'y', 'bark', .02, 12, r2=.085); crown = []
        for k in range(9):
            a = k*2.4+random.uniform(-.3, .3); q = random.uniform(.5, 1.25); y = 2.7+random.uniform(0, 1.7); e = (q*math.cos(a), y, q*math.sin(a)); crown.append((e, random.uniform(.75, 1.1)))
            m.tube([(0, 2.0+.1*k, 0), (e[0]*.45, y*.55+1.1, e[2]*.45), e], .028, 'bark', 6)
        crown.append(((0, 4.3, 0), 1.1)); b = bmesh.new(); uv = b.loops.layers.uv.new('UVMap')
        for c, r in crown:
            for _ in range(46):
                d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized(); p = Vector(c)+d*r*random.uniform(.55, 1.0)
                n = (d+Vector((random.uniform(-.7, .7), random.uniform(-.7, .7), random.uniform(-.7, .7)))).normalized(); u = n.cross(Vector((.3, 1, .2))).normalized(); v = n.cross(u); h = random.uniform(.24, .40)
                f = b.faces.new([b.verts.new(p+u*(sx*h)+v*(sy*h)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
                for l, w in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[uv].uv = w
        m._merge(b, 'leaf', Matrix.Identity(4)); m.done('tree%d' % t, None, (0, 0, 0), 180)
    for i, col in enumerate(('paint_white', 'paint_dark', 'paint_red', 'paint_blue', 'paint_grey')):
        m = M(); m.prism([(-2.1, .32), (2.1, .32), (2.12, .62), (1.95, .80), (1.0, .92), (-1.75, .98), (-2.1, .85)], 1.74, (0, 0, 0), 'x', col, .06); m.prism([(1.0, .90), (.35, 1.40), (-1.05, 1.42), (-1.75, .96)], 1.5, (0, 0, 0), 'x', 'glass_black', .05); m.prism([(.33, 1.37), (.25, 1.44), (-.95, 1.46), (-1.08, 1.38)], 1.42, (0, 0, 0), 'x', col, .02)
        for z in (-1.3, 1.32):
            for s in (-1, 1): m.cyl(.32, .20, (s*.80, .32, z), 'x', 'rubber', .03, 24); m.cyl(.19, .21, (s*.80, .32, z), 'x', 'alu', .02, 16)
        for s in (-1, 1): m.box((.34, .10, .04), (s*.6, .68, 2.07), 'plastic_white', .01); m.box((.30, .10, .04), (s*.62, .78, -2.06), 'plastic_red', .01)
        m.done('car%d' % i)
    for i in range(4):
        b = _ico(1, random, .35, 1); m = M(); m._merge(b, ('concrete2', 'render', 'concrete2', 'spandrel')[i], Matrix.Diagonal((.5+.2*i, .22, .45, 1))); m.done('chunk%d' % i, None, (0, 0, 0), 20)
    m = M(); m.bb((-1.5, -.08, -.004), (1.5, .08, .004), 'paint_black', .002); m.bb((-1.5, .07, -.06), (1.5, .08, .06), 'paint_black', .002); m.bb((-1.5, -.08, -.06), (1.5, -.07, .06), 'paint_black', .002); m.done('chunk4')
    m = M(); m.prism([(-.5, -.4), (.6, -.3), (.2, .6)], .012, (0, 0, 0), 'z', 'glass', 0); m.done('chunk5'); save('t_arredi', uv=True)
def _ico(r, rnd, j=.18, sub=2):
    b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=sub, radius=r)
    for v in b.verts: v.co *= 1+rnd.uniform(-j, j)
    return b

globals()[sys.argv[-1]]()
