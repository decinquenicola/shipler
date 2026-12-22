import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
# Origine: centro pavimento cabina, y=0 = piano di calpestio
start(); X, Z0, Z1, H = 0.55, -0.50, 0.86, 2.15
B = 'brushed'
# --- pianale e involucro
m = M(); m.bb((-X-.035, -.08, Z0-.035), (X+.035, -.004, .90), 'paint_grey'); m.bb((-X, -.004, Z0), (X, 0, Z1), 'rubber', 0)
for x in (-.35, 0, .35): m.box((.06, .06, 1.3), (x, -.11, .18), 'galv')
m.done('S_floor')
def panels(m, axis, c, a, b, y0, y1, n, side):
    w = (b-a)/n
    for k in range(n):
        p, q = a+k*w+.0015, a+(k+1)*w-.0015
        if axis == 'x': m.bb((c, y0, p), (c+side*.012, y1, q), B, .0025)
        else: m.bb((p, y0, c), (q, y1, c+side*.012), B, .0025)
m = M()
panels(m, 'x', -X, Z0, Z1, .10, 2.13, 3, -1); m.bb((-X-.035, 0, Z0-.035), (-X-.013, H+.02, .90), 'galv', .001)
m.done('S_wallL')
m = M()
panels(m, 'x', X, Z0, .385, .10, 2.13, 2, 1); panels(m, 'x', X, .615, Z1, .10, 2.13, 1, 1)
m.bb((X, .10, .385), (X+.012, .63, .615), B); m.bb((X, 1.87, .385), (X+.012, 2.13, .615), B)
m.bb((X+.013, 0, Z0-.035), (X+.035, H+.02, .38), 'galv', .001); m.bb((X+.013, 0, .62), (X+.035, H+.02, .90), 'galv', .001)
m.bb((X+.013, 0, .38), (X+.035, .62, .62), 'galv', .001); m.bb((X+.013, 1.88, .38), (X+.035, H+.02, .62), 'galv', .001)
# vano bottoniera
m.bb((X+.066, .62, .38), (X+.070, 1.88, .62), 'galv', 0); m.bb((X, .62, .378), (X+.07, 1.88, .384), 'galv', 0); m.bb((X, .62, .616), (X+.07, 1.88, .622), 'galv', 0)
m.bb((X, .62, .38), (X+.07, .626, .62), 'galv', 0); m.bb((X, 1.874, .38), (X+.07, 1.88, .62), 'galv', 0)
m.done('S_wallR')
m = M(); panels(m, 'z', Z0, -X, X, .10, 2.13, 3, -1); m.bb((-X-.035, 0, Z0-.035), (X+.035, H+.02, Z0-.013), 'galv', .001); m.done('S_wallB')
m = M()
for s in (-1, 1): m.bb((s*.40, 0, Z1), (s*(X+.035), 2.15, .90), B, .003)
m.bb((-X, 2.05, Z1), (X, 2.17, .90), B, .003); m.done('S_front')
m = M()  # zoccolo e corrimano
for s in (-1, 1): m.bb((s*X, 0, Z0), (s*(X-.004), .095, Z1), 'steel', .001)
m.bb((-X, 0, Z0), (X, .095, Z0+.004), 'steel', .001)
m.cyl(.018, .94, (0, .95, Z0+.055), 'x', 'chrome', .004, 24)
for s in (-1, 1): m.sphere(.018, (s*.47, .95, Z0+.055), 'chrome'); m.cyl(.008, .055, (s*.38, .95, Z0+.027), 'z', 'chrome'); m.cyl(.02, .005, (s*.38, .95, Z0+.003), 'z', 'chrome')
m.done('handrail')
# --- cielino con botola (x -.50..-.05, z -.45..0)
m = M(); hx0, hx1, hz0, hz1 = -.50, -.05, -.45, 0.0
for a, c in (((-X, Z0), (X, hz0)), ((-X, hz1), (X, Z1)), ((-X, hz0), (hx0, hz1)), ((hx1, hz0), (X, hz1))):
    m.bb((a[0], H, a[1]), (c[0], H+.012, c[1]), 'plastic_white', .001); m.bb((a[0]-.034*(a[0] == -X), H+.02, a[1]-.034*(a[1] == Z0)), (c[0]+.034*(c[0] == X), H+.045, c[1]+.04*(c[1] == Z1)), 'plate', .001)
for a, c in (((hx0-.004, hz0), (hx0, hz1)), ((hx1, hz0), (hx1+.004, hz1)), ((hx0, hz0-.004), (hx1, hz0)), ((hx0, hz1), (hx1, hz1+.004))): m.bb((a[0], H, a[1]), (c[0], H+.045, c[1]), 'galv', 0)
m.done('S_roof')
m = M(); m.bb((0, -.012, 0), (.446, 0, .446), 'plastic_white', .001); m.bb((0, .02, 0), (.446, .032, .446), 'plate', .001); m.bb((.02, 0, .02), (.426, .02, .426), 'galv', 0); m.box((.09, .02, .02), (.38, -.02, .22), 'chrome', .004); m.box((.09, .025, .02), (.38, .045, .22), 'paint_yellow', .004)
m.done('P__HATCH', None, (hx0+.002, H+.013, hz0+.002))
for i, x in enumerate((-.27, .27)):
    m = M(); m.box((.40, .008, .62), (0, 0, 0), 'alu', .002); m.box((.36, .008, .58), (0, -.003, 0), 'lamp_car%d' % i, .002); m.done('P__LAMP%d' % i, None, (x, H-.002, .42))
m = M(); m.cyl(.03, .008, (0, 0, 0), 'y', 'lamp_emerg', .002); m.done('emerg', None, (.27, H-.003, -.25))
# --- bottoniera (piastra rimovibile e retro)
CP = (X-.004, 1.25, .5)
m = M(); m.box((.008, 1.24, .226), (0, 0, 0), B, .003); m.box((.004, .10, .16), (-.004, .47, 0), 'glass_black', .002)
m.box((.003, .05, .12), (-.005, -.36, 0), 'steel', .001); m.box((.002, .012, .10), (-.005, .33, 0), 'plastic_black', 0)
for y in (-.6, .6):
    for z in (-.1, .1): m.screw((-.004, y, z), 'x', .007, sgn=-1)
for k in range(5):
    for j in range(5): m.cyl(.0025, .001, (-.0045, -.27+k*.01, -.02+j*.01), 'x', 'plastic_black', 0, 8)
m.done('P__CCOV', None, CP)
def button(n, pos, parent, ax='x', sgn=-1, col='chrome', r=.0185, face='button'):
    m = M(); m.ring(r+.004, r, .006, (0, 0, 0), ax, 'chrome', .001, 32); o = {'x': (sgn*.003, 0, 0), 'z': (0, 0, sgn*.003)}[ax]; m.cyl(r-.001, .010, o, ax, face, .0022, 32); return m.done(n, parent, pos)
for i in range(6): button('P__C%d' % i, (X-.012, 1.36+(i//2)*.072, .5+(.038 if i % 2 == 0 else -.038)), None)
for n, z, f in (('CDO', .538, 'button'), ('CDC', .462, 'button')): button('P__'+n, (X-.012, 1.27, z), None, face=f)
button('P__CAL', (X-.012, 1.195, .5), None, face='button_yellow')
m = M(); m.box((.003, .34, .15), (0, 0, 0), 'pcb', 0); m.box((.012, .03, .03), (-.007, .02, .01), 'plastic_black', .001); m.box((.016, .03, .07), (-.008, -.13, 0), 'plastic_green', .002)
for k in range(7): m.box((.008, .012, .006), (-.005, .1-.018*k, -.05), 'plastic_black', .0005); m.cyl(.005, .012, (-.007, .12, -.05+.017*k), 'x', 'alu', .001, 14)
m.done('P__COP', None, (X+.058, 1.27, .5))
# --- porte e soglia
m = M(); m.bb((-.86, -.03, .902), (.86, -.002, .985), 'alu', .002)
for z in (.925, .935): m.bb((-.86, -.0025, z-.004), (.86, -.0005, z+.002), 'plastic_black', 0)
m.bb((-.42, -.62, .97), (.42, -.03, .974), 'galv', .001); m.box((.84, .06, .002), (0, -.60, .955), 'galv', 0, rot(-20)); m.done('S_sill')
for n, s in (('L', -1), ('R', 1)):
    m = M(); m.bb((0, .006, -.014), (s*.42, 2.09, .014), B, .003); m.bb((s*.02, 2.09, -.008), (s*.40, 2.20, .008), 'galv', .002)
    for x in (.09, .33): m.cyl(.032, .014, (s*x, 2.185, .014), 'z', 'plastic_black', .002); m.cyl(.01, .03, (s*x, 2.185, .014), 'z', 'steel')
    m.bb((0, .006, -.016), (s*.004, 2.09, .016), 'rubber', 0)
    m.done('P__CDOOR___'+n, None, (0, 0, .93))
# --- arcata, travi
m = M()
for s in (-1, 1):
    m.bb((s*.612, -.30, .10), (s*.622, 2.72, .20), 'paint_yellow'); m.bb((s*.612, -.30, .10), (s*.665, 2.72, .108), 'paint_yellow'); m.bb((s*.612, -.30, .192), (s*.665, 2.72, .20), 'paint_yellow')
    for y in (.1, 1.0, 2.1): m.bolt((s*.612, y, .15), 'x', .011, sgn=-s)
for z in (.07, .23): m.bb((-.665, 2.56, z-.02), (.665, 2.72, z+.02), 'paint_yellow', .004); m.bb((-.665, -.30, z-.02), (.665, -.14, z+.02), 'paint_yellow', .004)
m.box((.24, .025, .22), (0, 2.735, .15), 'steel', .003); m.box((.24, .025, .22), (0, -.31, .15), 'steel', .003); m.done('S_sling')
m = M()
for k in range(5):
    x = -.052+.026*k; m.cyl(.008, .16, (x, 2.80, .15), 'y', 'steel', .002, 14); m.cyl(.011, .06, (x, 2.90, .15), 'y', 'steel', .003, 14, r2=.007)
    n = 8; m.tube([(x+.010*math.cos(2*math.pi*j/8), 2.62+.07*j/(n*8), .15+.010*math.sin(2*math.pi*j/8)) for j in range(n*8+1)], .0022, 'steel', 6); m.cyl(.011, .01, (x, 2.605, .15), 'y', 'brass', .001, 6)
m.done('hitch')
k = 1
for s in (-1, 1):
    for y in (2.76, -.34):
        m = M(); m.box((.09, .03, .13), (0, -.015 if y > 0 else .015, 0), 'paint_black', .003); m.bb((s*.0, 0, -.045), (s*.075, .09 if y > 0 else -.09, -.012), 'paint_black', .003); m.bb((s*0, 0, .012), (s*.075, .09 if y > 0 else -.09, .045), 'paint_black', .003); m.bb((s*.02, .005, -.012), (s*.075, .085 if y > 0 else -.085, .012), 'plastic_red', .001)
        m.done('P__SHOES' + ('' if k == 1 else '___%d' % k), None, (s*.665, y, .15)); k += 1
for i, s in enumerate((-1, 1)):
    m = M(); m.box((.10, .15, .05), (0, 0, -.045), 'paint_red', .004); m.box((.10, .15, .05), (0, 0, .045), 'paint_red', .004)
    m.prism([(.010, -.06), (.022, -.06), (.018, .06), (.010, .06)], .06, (s*.02, 0, 0), 'x', 'steel', .001); m.prism([(-.010, -.06), (-.022, -.06), (-.018, .06), (-.010, .06)], .06, (s*.02, 0, 0), 'x', 'steel', .001)
    m.done('P__SG%d' % i, None, (s*.70, -.20, .15))
m = M(); m.bb((-.80, 2.32, -.02), (-.62, 2.345, .02), 'paint_red', .003); m.bb((-.655, 2.32, -.27), (-.63, 2.345, .02), 'paint_red', .003); m.bb((-.82, 2.31, -.28), (-.63, 2.355, -.23), 'paint_red', .003); m.cyl(.008, 2.5, (-.64, 1.08, .0), 'y', 'steel', .001, 12); m.cyl(.012, 1.28, (0, 2.333, .01), 'x', 'steel', .002, 16); m.done('P__SGL')
# --- tetto: operatore porte
m = M(); m.bb((-.86, 2.13, .906), (.86, 2.42, .912), 'galv', .001); m.bb((-.84, 2.215, .912), (.84, 2.225, .955), 'steel', .002); m.bb((-.84, 2.14, .912), (.84, 2.15, .950), 'steel', .002)
for s in (-1, 1): m.bb((s*.5, 2.19, .60), (s*.52, 2.38, .906), 'galv', .002)
m.cyl(.045, .02, (.74, 2.34, .935), 'z', 'alu', .002); m.cyl(.045, .02, (-.74, 2.34, .935), 'z', 'alu', .002); m.done('S_header')
m = M(); m.cyl(.055, .13, (0, 0, 0), 'z', 'paint_black', .006, 32); m.box((.05, .04, .06), (0, .06, -.02), 'plastic_black', .004); m.done('P__DMOT', None, (-.74, 2.34, .835))
m = M(); m.bb((-.74, .043, -.006), (.74, .046, .006), 'rubber', 0); m.bb((-.74, -.046, -.006), (.74, -.043, .006), 'rubber', 0); m.done('P__DBELT', None, (0, 2.34, .935))
m = M(); m.box((.28, .16, .09), (0, 0, 0), 'paint_grey', .005); m.box((.2, .08, .002), (0, .0, -.046), 'plastic_white', 0); m.done('P__DOP', None, (.27, 2.30, .84))
m = M(); m.box((.012, .30, .03), (-.03, 0, 0), 'steel', .002); m.box((.012, .30, .03), (.03, 0, 0), 'steel', .002); m.box((.09, .03, .012), (0, 0, -.016), 'steel', .002); m.done('P__SKATE', None, (.10, 2.10, .985))
m = M(); m.box((.07, .035, .03), (0, 0, 0), 'plastic_grey', .003); m.box((.03, .012, .015), (0, -.022, 0), 'copper', .001); m.done('P__KTC', None, (0, 2.27, .93))
m = M(); m.bb((-.012, 0, -.012), (.012, 1.95, .012), 'plastic_black', .003)
for k in range(24): m.cyl(.004, .002, (.012, .06+k*.08, 0), 'x', 'glass_red', 0, 10)
m.done('P__PHS', None, (-.405, .05, .905)); m = M(); m.bb((-.012, 0, -.012), (.012, 1.95, .012), 'plastic_black', .003); m.done('P__PHS___2', None, (.405, .05, .905))
# --- tetto: apparecchi
RY = H+.045
m = M(); m.box((.44, .10, .26), (0, .05, 0), 'paint_grey', .004); m.done('xbox_dummy') if False else None
m = M(); m.bb((-.23, 0, -.14), (.23, .004, .14), 'paint_grey'); m.bb((-.23, 0, -.14), (-.227, .09, .14), 'paint_grey', .001); m.bb((.227, 0, -.14), (.23, .09, .14), 'paint_grey', .001); m.bb((-.23, 0, -.14), (.23, .09, -.137), 'paint_grey', .001); m.bb((-.23, 0, .137), (.23, .09, .14), 'paint_grey', .001)
m.done('xbox', None, (.31, RY, -.30))
m = M(); m.bb((-.235, 0, -.29), (.235, .012, 0), 'paint_grey', .003); m.box((.10, .001, .05), (0, .0125, -.14), 'label_warn', 0); m.done('P__XBOX', None, (.31, RY+.09, -.155))
empty('mk_xbox', (.31, RY+.006, -.30))
m = M(); m.box((.34, .20, .09), (0, 0, 0), 'paint_yellow', .008); m.box((.32, .18, .002), (0, 0, .046), 'plastic_grey', .001); m.bb((-.02, -.14, -.02), (.02, -.10, .02), 'steel'); m.done('insp_box', None, (-.30, 2.86, .15))
def knob(n, pos, kind):
    m = M(); m.ring(.022, .016, .008, (0, 0, .002), 'z', 'chrome', .001)
    if kind == 'sel': m.cyl(.016, .02, (0, 0, .008), 'z', 'plastic_black', .002); m.box((.008, .032, .014), (0, 0, .022), 'plastic_black', .002); m.box((.002, .012, .001), (0, .009, .0295), 'plastic_white', 0)
    elif kind == 'stop': m.cyl(.014, .02, (0, 0, .008), 'z', 'plastic_red'); m.lathe([(0, .034), (.014, .033), (.023, .026), (.024, .018), (.012, .016), (0, .016)], (0, 0, 0), 'z', 'plastic_red', 32)
    else: m.cyl(.0155, .014, (0, 0, .006), 'z', kind, .002)
    m.done(n, None, pos)
knob('P__JREC', (-.41, 2.86, .197), 'sel'); knob('P__BRU', (-.34, 2.895, .197), 'plastic_white'); knob('P__BRD_', (-.34, 2.825, .197), 'plastic_black'); knob('P__JHC', (-.24, 2.86, .197), 'stop')
m = M(); m.cyl(.11, .06, (0, .03, 0), 'y', 'plastic_grey', .008, 40)
for k in range(5): m.torus(.02+.02*k, .002, (0, .062, 0), 'y', 'plastic_black', 32, 6)
m.done('P__FAN', None, (-.33, RY, .40))
m = M(); m.box((.15, .10, .08), (0, .05, 0), 'plastic_black', .005); m.cyl(.006, .012, (-.05, .105, 0), 'y', 'copper'); m.cyl(.006, .012, (.05, .105, 0), 'y', 'steel'); m.box((.12, .05, .001), (0, .05, .041), 'label_warn', 0); m.done('P__BATT', None, (.40, RY, .10))
m = M(); m.lathe([(0, .05), (.03, .045), (.055, .02), (.06, 0), (0, 0)], (0, 0, 0), 'y', 'paint_red', 32); m.done('bell', None, (.40, RY, .28))
m = M(); m.box((.05, .04, .05), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.008, .05, (0, -.03, 0), 'y', 'steel'); m.done('P__KL', None, (.15, 2.79, .15))
m = M(); m.box((.05, .10, .035), (0, 0, 0), 'plastic_blue', .004); m.bb((-.07, -.02, -.01), (-.02, .02, .01), 'galv', .001); m.done('P__KSE', None, (.68, 2.40, -.30)); m = M(); m.bb((.57, 2.19, -.31), (.60, 2.44, -.29), 'galv', .001); m.done('kse_arm')
m = M(); m.box((.04, .08, .035), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.005, .04, (-.02, .03, 0), 'x', 'steel'); m.done('P__KF', None, (-.59, 2.39, -.08))
save('car')
