import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
# Quadro di manovra. Origine: base, centro, piano della parete; guarda +z
start(); W, H, D = 1.12, 1.95, .32; G = 'paint_ral'
m = M(); m.bb((-W/2, .1, 0), (W/2, H, .004), G, 0); m.bb((-W/2, .1, 0), (-W/2+.004, H, D), G, .001); m.bb((W/2-.004, .1, 0), (W/2, H, D), G, .001); m.bb((-W/2, H-.004, 0), (W/2, H, D), G, .001); m.bb((-W/2, .1, 0), (W/2, .104, D), G, .001)
m.bb((-W/2, 0, .01), (W/2, .1, D-.01), 'paint_black', .003); m.bb((-W/2+.03, .14, .03), (W/2-.03, H-.05, .034), 'galv', .001)
for x in (-W/2, W/2-.02): m.bb((x, .1, D-.02), (x+.02, H, D), G, .001)
for y in (.1, H-.02): m.bb((-W/2, y, D-.02), (W/2, y+.02, D), G, .001)
def duct(a, b):
    m.bb(a, b, 'plastic_grey', .002); hz = abs(b[0]-a[0]) > abs(b[1]-a[1])
    n = int((b[0]-a[0] if hz else b[1]-a[1])/.0125)
    for k in range(1, n):
        if hz:
            x = a[0]+k*.0125; m.bb((x-.002, a[1]-.0004, a[2]+.01), (x+.002, a[1]+.0002, b[2]-.008), 'plastic_black', 0); m.bb((x-.002, b[1]-.0002, a[2]+.01), (x+.002, b[1]+.0004, b[2]-.008), 'plastic_black', 0)
for y in (1.80, 1.435, .975, .725, .535, .35): duct((-.48, y-.02, .035), (.48, y+.02, .085))
for x in (-.50, .50): duct((x-.02, .16, .035), (x+.02, 1.86, .085))
for y, a, b in ((1.62, -.48, .06), (.85, -.48, .0), (.64, -.48, .48), (.445, -.48, .48), (.255, -.48, .48)): m.bb((a, y-.0175, .036), (b, y+.0175, .043), 'steel', .001)
m.done('cabinet')
m = M(); m.bb((0, 0, 0), (W-.004, H-.104, .018), G, .003); m.box((.02, .14, .03), (W-.06, .95, .03), 'plastic_black', .005); m.box((.17, .15, .001), (.28, 1.55, .0185), 'label_volt', 0); m.box((.26, .06, .002), (W/2, 1.66, .019), 'alu', .0005)
for y in (.2, 1.65): m.cyl(.008, .08, (0, y, .009), 'y', 'steel')
m.done('P__PDOOR', None, (-W/2+.002, .102, D)); empty('mk_brand', (0, 0, 0))
def brk(n, x, w, poles, sw=False):
    m = M(); m.box((w, .085, .065), (0, 0, 0), 'plastic_white', .002); m.box((w, .045, .012), (0, 0, .037), 'plastic_white', .002)
    for k in range(poles):
        px = (k-(poles-1)/2)*w/poles
        for y in (-.034, .034): m.cyl(.0032, .001, (px, y, .0325), 'z', 'steel', 0, 12)
        m.box((w/poles*.55, .006, .001), (px, -.017, .0432), 'plastic_blue', 0)
    m.done('P__'+n, None, (x, 1.62, .078)); m = M(); m.box((w*.72, .010, .02), (0, .004, .006), 'plastic_black' if not sw else 'plastic_red', .002); m.done('LV_'+n, None, (x, 1.62, .122))
brk('QS', -.42, .080, 3, True); brk('F1', -.325, .054, 3); brk('FC', -.265, .018, 1); brk('FL', -.235, .018, 1)
for n, x in (('F110', -.19), ('F24', -.155)):
    m = M(); m.box((.018, .08, .058), (0, 0, 0), 'plastic_white', .002); m.box((.016, .038, .016), (0, 0, .036), 'plastic_grey', .003); m.cyl(.0025, .001, (0, .012, .0445), 'z', 'glass_red', 0); m.done('P__'+n, None, (x, 1.62, .074))
for n, x in (('SWC', -.10), ('SWS', -.06)):
    m = M(); m.box((.02, .08, .058), (0, 0, 0), 'plastic_white', .002); m.box((.012, .022, .014), (0, 0, .032), 'plastic_green', .002); m.done('P__'+n, None, (x, 1.62, .074))
m = M()
for k in range(9): m.box((.085, .10, .003), (0, 0, -.03+k*.0075), 'steelworn', 0)
for x in (-.0,): m.cyl(.034, .062, (x, 0, 0), 'y', 'copper', .004, 32); m.box((.075, .004, .075), (0, .033, 0), 'plastic_black', .001); m.box((.075, .004, .075), (0, -.033, 0), 'plastic_black', .001)
m.box((.11, .008, .08), (0, -.054, 0), 'steel', .002); m.box((.08, .012, .018), (0, .055, .02), 'plastic_green', .001); m.done('P__T1', None, (.16, 1.62, .085))
m = M(); m.box((.12, .125, .10), (0, 0, 0), 'alu', .003)
for k in range(9):
    for j in range(5): m.box((.008, .003, .001), (-.04+k*.01, .035-j*.008, .0502), 'plastic_black', 0)
m.cyl(.003, .002, (.045, -.045, .051), 'z', 'led_green', 0); m.box((.10, .012, .02), (0, .058, .045), 'plastic_green', .001); m.done('P__PSU', None, (.34, 1.62, .086))
# inverter
m = M(); m.box((.23, .38, .17), (0, 0, 0), 'plastic_dgrey', .008); m.box((.21, .36, .012), (0, 0, .088), 'plastic_grey', .005); m.box((.10, .13, .012), (0, .08, .097), 'plastic_black', .004); m.box((.075, .035, .002), (0, .115, .1035), 'lcd', .0005)
for r in range(3):
    for c in range(3): m.box((.018, .010, .003), (-.026+c*.026, .075-r*.018, .1035), ['plastic_grey', 'plastic_red', 'plastic_green'][(r*3+c == 6)+2*(r*3+c == 8)], .001)
for k in range(14): m.box((.004, .002, .12), (-.09+k*.0138, .1905, 0), 'plastic_black', 0)
m.box((.18, .045, .002), (0, -.135, .0945), 'plastic_white', .0005); m.done('P__VF', None, (-.34, 1.205, .12)); empty('mk_vf', (-.34, 1.32, .226))
# scheda
import random; random.seed(4)
m = M(); m.box((.50, .36, .0025), (0, 0, 0), 'pcb', 0)
for x in (-.24, .24):
    for y in (-.17, .17): m.cyl(.004, .02, (x, y, -.008), 'y' if 0 else 'z', 'brass', 0, 8)
m.box((.036, .036, .004), (-.02, .06, .003), 'plastic_black', .0008); m.box((.02, .046, .004), (.05, .06, .003), 'plastic_black', .0008); m.box((.046, .02, .005), (.11, .10, .003), 'plastic_black', .0008)
for k in range(60): m.box((.004+random.random()*.006, .004, .002+random.random()*.003), (random.uniform(-.22, .22), random.uniform(-.06, .15), .002), random.choice(['plastic_black', 'plastic_brown', 'alu', 'plastic_black']), 0)
for k in range(8): m.cyl(.006, .014, (.15+(k % 4)*.02, .0+(k//4)*.03, .008), 'z', 'plastic_blue' if k % 3 else 'alu', .001, 16)
for y, c in ((.168, 'plastic_green'), (-.168, 'plastic_green')):
    for k in range(6): m.box((.066, .016, .016), (-.19+k*.076, y, .009), c, .001)
m.box((.11, .05, .012), (-.17, .10, .007), 'plastic_black', .002); m.box((.095, .036, .002), (-.17, .10, .0135), 'lcd', .0005)
m.done('P__BRD', None, (.17, 1.205, .055)); empty('mk_lcd', (0, 1.305, .0705)); empty('mk_leds', (.17-.09, 1.205+.02, .058))
for k, n in enumerate(('RSH', 'RSB', 'RDO', 'RDC', 'RVE', 'RVU', 'RVD')):
    m = M(); m.box((.028, .032, .026), (0, 0, 0), 'relay', .002); m.box((.022, .012, .0005), (0, .006, .0133), 'plastic_white', 0); m.done('P__'+n, None, (-.03+k*.042, 1.105, .070))
m = M(); m.box((.014, .014, .006), (0, 0, 0), 'plastic_black', .001); m.cyl(.0045, .008, (0, 0, .005), 'z', 'plastic_red', .001, 16); m.done('P__RSTB', None, (.10, 1.31, .060))
# contattori: corpo, armatura, bobina
for n, x in (('SH', -.38), ('SB', -.22)):
    m = M(); m.box((.09, .085, .06), (0, 0, 0), 'plastic_dgrey', .003); m.box((.07, .05, .025), (0, 0, .04), 'plastic_dgrey', .003)
    for k in range(4):
        for y in (-.033, .033): m.cyl(.004, .002, (-.033+k*.022, y, .031), 'z', 'steel', 0, 12)
    m.done(n+'_body', None, (x, .855, .08)); m = M(); m.box((.045, .018, .014), (0, 0, 0), 'plastic_grey', .002); m.box((.012, .010, .008), (0, 0, .009), 'plastic_red', .001); m.done('P__'+n, None, (x, .855, .136))
    m = M(); m.box((.092, .03, .058), (0, 0, 0), 'plastic_black', .003); m.box((.04, .012, .001), (0, 0, .0295), 'plastic_white', 0); m.done('P__'+n+'C', None, (x, .795, .078))
m = M(); m.box((.08, .08, .05), (0, 0, 0), 'plastic_yellow', .004); m.cyl(.014, .02, (0, 0, .03), 'z', 'plastic_red'); m.lathe([(0, .062), (.014, .061), (.023, .054), (.024, .044), (.012, .040), (0, .04)], (0, 0, 0), 'z', 'plastic_red', 32); m.done('P__JHM', None, (.40, .855, .085))
m = M(); m.box((.09, .06, .045), (0, 0, 0), 'plastic_white', .003); m.cyl(.019, .004, (0, 0, .023), 'z', 'plastic_black', .001); m.done('socket', None, (.20, .855, .06))
for i, y in enumerate((.64, .445, .255)): empty('mk_strip%d' % i, (0, y, .043))
save('panel')
