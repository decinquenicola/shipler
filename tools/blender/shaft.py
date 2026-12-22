import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
start(); YB, YT = -1.4, 19.75
def rail(m, x, z, s, head, base, th, y0, y1):
    m.bb((x, y0, z-base/2), (x+s*.010, y1, z+base/2), 'steelworn', .001); m.bb((x-s*head, y0, z-th/2), (x, y1, z+th/2), 'steel', .001)
for i, s in enumerate((-1, 1)):
    m = M(); rail(m, s*.775, .15, s, .062, .09, .016, YB+.02, YT); m.done('P__RAILS'+('' if i == 0 else '___2'))
    m = M(); rail(m, s*.60, -.88, s, .045, .06, .010, YB+.02, YT)
    for k in range(9):
        y = -.4+k*2.45
        m.bb((s*.785, y-.03, .07), (s*.948, y-.024, .23), 'galv', .001); m.bb((s*.785, y-.03, .09), (s*.791, y+.04, .21), 'galv', .001); m.bb((s*.942, y-.03, .07), (s*.948, y+.07, .23), 'galv', .001)
        for z in (.11, .19): m.bolt((s*.785, y+.015, z), 'x', .009, sgn=-s); m.bolt((s*.942, y+.04, z), 'x', .010, sgn=-s)
        m.bb((s*.61, y-.03, -.93), (s*.948, y-.024, -.83), 'galv', .001); m.bb((s*.61, y-.03, -.91), (s*.616, y+.03, -.85), 'galv', .001)
    m.done('rails_fix%d' % i)
# contrappeso (origine: suolo pattini = quota yw)
save_objs = []
m = M()
for s in (-1, 1): m.bb((s*.50, -.35, -.93), (s*.54, 2.15, -.83), 'paint_black', .003); m.box((.05, .10, .06), (s*.555, 2.12, -.88), 'plastic_red', .003); m.box((.05, .10, .06), (s*.555, -.30, -.88), 'plastic_red', .003)
m.bb((-.54, 2.07, -.93), (.54, 2.17, -.83), 'paint_black', .003); m.bb((-.54, -.37, -.93), (.54, -.27, -.83), 'paint_black', .003); m.box((.2, .03, .12), (0, -.385, -.88), 'steel')
for k in range(5): m.cyl(.008, .14, (-.052+.026*k, 2.23, -.88), 'y', 'steel', .002, 14); m.cyl(.011, .06, (-.052+.026*k, 2.31, -.88), 'y', 'steel', .003, 14, r2=.007)
m.done('P__CWT')
m = M(); m.box((.99, .066, .15), (0, 0, 0), 'iron', .005); m.done('cw_block', None, (0, 0, -.88))
# fossa
for i, x in enumerate((-.28, .28)):
    m = M(); m.box((.22, .50, .22), (0, .25, 0), 'paint_yellow', .008); m.cyl(.055, .10, (0, .55, 0), 'y', 'paint_black', .004); m.done('buf_base%d' % i, None, (x, YB, .15))
    m = M(); n = 6; m.tube([(.05*math.cos(2*math.pi*j/16), .34*j/(n*16), .05*math.sin(2*math.pi*j/16)) for j in range(n*16+1)], .009, 'paint_yellow', 10); m.cyl(.07, .02, (0, .35, 0), 'y', 'rubber', .004); m.done('P__BUFC%d' % i, None, (x, YB+.58, .15))
m = M(); m.box((.22, .22, .16), (0, .11, 0), 'paint_yellow', .008); n = 5; m.tube([(.05*math.cos(2*math.pi*j/16), .22+.28*j/(n*16), .05*math.sin(2*math.pi*j/16)) for j in range(n*16+1)], .010, 'paint_yellow', 10); m.cyl(.07, .02, (0, .51, 0), 'y', 'rubber', .004); m.done('P__BUFW', None, (0, YB, -.88))
m = M(); m.box((.05, .08, .04), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.004, .06, (0, .05, 0), 'y', 'steel'); m.done('P__KP', None, (-.10, YB+.55, .15)); m = M(); m.bb((-.115, YB, .135), (-.085, YB+.51, .165), 'galv'); m.done('kp_post')
p = [(.02, -.02), (.035, -.02), (.04, -.008), (.115, -.008), (.125, -.016), (.152, -.016), (.143, 0), (.152, .016), (.125, .016), (.115, .008), (.04, .008), (.035, .02), (.02, .02)]
m = M(); m.lathe(p, (0, 0, 0), 'x', 'paint_yellow', 48); m.done('gtens_wheel', None, (-.80, YB+.42, -.40))
m = M(); m.box((.10, .16, .22), (0, -.17, 0), 'iron', .008); m.bb((-.03, -.12, -.02), (-.024, .03, .02), 'paint_black'); m.bb((.024, -.12, -.02), (.03, .03, .02), 'paint_black'); m.cyl(.01, .08, (0, 0, 0), 'x', 'steel'); m.done('P__GTENS', None, (-.80, YB+.42, -.40))
m = M(); m.box((.04, .07, .05), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.005, .05, (.03, .02, 0), 'x', 'steel'); m.done('P__KSSBV', None, (-.90, YB+.50, -.22))
m = M(); m.box((.05, .10, .10), (0, 0, 0), 'plastic_yellow', .006); m.cyl(.014, .02, (.03, 0, 0), 'x', 'plastic_red'); m.lathe([(0, .062), (.014, .061), (.023, .054), (.024, .044), (.012, .040), (0, .04)], (0, 0, 0), 'x', 'plastic_red', 32); m.done('P__JHSG', None, (-.92, .35, .72))
m = M()  # scaletta di fossa, parete sinistra davanti
for z in (.42, .72 - .02): m.bb((-.90, YB, z-.015), (-.87, .9, z+.015), 'galv', .003)
for k in range(8): m.cyl(.011, .28, (-.885, YB+.2+k*.25, .56), 'z', 'galv', .002, 14)
m.done('ladder')
# interruttori di vano (parete destra dietro): corpo + leva a rullo
def lim(n, y, z, col='plastic_yellow'):
    m = M(); m.box((.05, .09, .045), (0, 0, 0), col, .005); m.box((.012, .07, .012), (-.045, .03, 0), 'steel', .002, rot(0, 0, 25)); m.cyl(.012, .012, (-.062, .062, 0), 'z', 'rubber', .001, 20); m.bb((.025, -.02, -.015), (.05, .02, .015), 'galv'); m.done(n, None, (.898, y, z))
lim('P__KNEU', 2.05, -.12); lim('P__KNEO', 18.6, -.12); lim('P__KSU', 3.1, -.12, 'plastic_blue'); lim('P__KSO', 17.4, -.12, 'plastic_blue')
for i in range(6):
    y = i*3.2+2.40
    m = M(); m.box((.014, .20, .03), (0, 0, 0), 'magnet', .003); m.done('P__MAG%d' % i, None, (.735, y, -.30)); m = M(); m.bb((.745, y-.02, -.31), (.948, y+.02, -.306), 'galv', .001); m.bb((.742, y-.40, -.315), (.746, y+.40, -.285), 'galv', .001); m.done('magarm%d' % i)
for i in range(7):
    y = -.55 if i == 0 else (i-1)*3.2+2.75
    m = M(); m.cyl(.07, .03, (0, 0, 0), 'x', 'plastic_grey', .006); m.lathe([(0, .075), (.03, .07), (.052, .045), (.058, .015), (0, .015)], (0, 0, 0), 'x', 'lamp_shaft', 28)
    for k in range(3): m.torus(.03+.015*k, .002, (.078-.016*k, 0, 0), 'x', 'steel', 24, 6)
    m.done('P__SLAMP%d' % i, None, (-.935, y, .62))
save('shaft')
