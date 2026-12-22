import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
start(); B = 'brushed'
# porta di piano: quota 0 = pavimento, coordinate x/z del vano
m = M(); m.bb((-.88, -.035, 1.015), (.88, -.002, 1.10), 'alu', .002)
for z in (1.055, 1.065): m.bb((-.88, -.0025, z-.004), (.88, -.0005, z+.002), 'plastic_black', 0)
m.bb((-.5, -.02, 1.10), (.5, 0, 1.33), 'marble', .001)
for s in (-1, 1): m.bb((s*.40, 0, 1.085), (s*.50, 2.18, 1.325), B, .003)
m.bb((-.50, 2.05, 1.085), (.50, 2.18, 1.325), B, .003); m.done('frame')
m = M(); m.bb((-.90, 2.12, 1.085), (.90, 2.42, 1.092), 'galv', .001); m.bb((-.88, 2.215, 1.05), (.88, 2.225, 1.085), 'steel', .002); m.bb((-.88, 2.14, 1.055), (.88, 2.15, 1.085), 'steel', .002)
for s in (-1, 1): m.cyl(.035, .012, (s*.80, 2.34, 1.07), 'z', 'plastic_black')
m.bb((-.8, 2.373, 1.068), (.8, 2.376, 1.072), 'rope', 0); m.bb((-.8, 2.304, 1.068), (.8, 2.307, 1.072), 'rope', 0); m.done('header')
for n, s in (('L', -1), ('R', 1)):
    m = M(); m.bb((0, .006, -.014), (s*.42, 2.09, .014), B, .003); m.bb((s*.02, 2.09, -.008), (s*.40, 2.20, .008), 'galv', .002)
    for x in (.09, .33): m.cyl(.032, .014, (s*x, 2.185, -.014), 'z', 'plastic_black', .002); m.cyl(.01, .03, (s*x, 2.185, -.014), 'z', 'steel')
    for y in (.4, 1.0, 1.6): m.bb((s*.03, y, -.024), (s*.39, y+.04, -.014), 'galv', .002)
    m.bb((0, .006, -.016), (s*.004, 2.09, .016), 'rubber', 0)
    if s > 0: m.ring(.012, .006, .004, (.06, 2.0, .015), 'z', 'chrome', .001, 24); m.prism([(.005*math.cos(a), .005*math.sin(a)) for a in (1.57, 3.66, 5.76)], .006, (.06, 2.0, .014), 'z', 'steel')
    m.done('P__LDOOR#___'+n, None, (0, 0, 1.06))
m = M(); m.box((.10, .05, .02), (0, 0, 0), 'steel', .003); m.box((.03, .08, .015), (.045, -.02, -.004), 'steel', .003); m.cyl(.018, .02, (-.03, -.02, -.018), 'z', 'rubber'); m.cyl(.018, .02, (.0, -.05, -.018), 'z', 'rubber'); m.done('P__LOCK#', None, (.09, 2.27, 1.045))
m = M(); m.box((.06, .035, .03), (0, 0, 0), 'plastic_grey', .003); m.box((.02, .012, .012), (.03, -.012, 0), 'copper', .001); m.done('P__KV#C', None, (-.02, 2.28, 1.045))
m = M(); m.bb((-.015, 0, -.015), (.015, 1.6, .015), 'galv', .002); m.cyl(.011, .3, (0, .9, -.018), 'y', 'iron', .003); m.done('P__DW#', None, (-.87, .55, 1.06))
# display di piano
m = M(); m.box((.26, .11, .03), (0, 0, 0), B, .004); m.box((.22, .08, .004), (0, 0, .015), 'glass_black', .001); m.done('hdisp', None, (0, 2.30, 1.325)); empty('mk_disp', (0, 2.30, 1.344))
# pulsantiera di piano
CX, CY, CZ = .72, 1.10, 1.314
m = M(); m.box((.10, .26, .006), (0, 0, 0), B, .0025); m.box((.06, .03, .003), (0, .085, .003), 'glass_black', .001); m.box((.05, .012, .001), (0, -.095, .0035), 'plastic_black', 0)
for y in (-.12, .12): m.screw((0, y, .003), 'z', .006)
m.done('P__LCOV#', None, (CX, CY, CZ)); empty('mk_lop', (CX, CY+.085, CZ+.0055))
for n, y in (('BU', .03), ('BD', -.03)):
    m = M(); m.ring(.0215, .0175, .006, (0, 0, 0), 'z', 'chrome', .001, 32); m.cyl(.0165, .010, (0, 0, .002), 'z', 'button', .002, 32); m.done('P__%s#' % n, None, (CX, CY+y, CZ+.005))
m = M(); m.box((.075, .17, .003), (0, 0, 0), 'pcb', 0); m.box((.02, .02, .006), (.01, 0, .004), 'plastic_black', .0005); m.box((.05, .014, .014), (0, -.07, .008), 'plastic_green', .001)
for k in range(5): m.box((.005, .009, .004), (-.025+k*.011, .05, .003), 'plastic_black', 0)
m.done('P__LOP#', None, (CX, CY, CZ-.040))
m = M(); m.bb((CX-.048, CY-.128, CZ-.056), (CX+.048, CY+.128, CZ-.054), 'plastic_grey', 0)
for s in (-1, 1): m.bb((CX+s*.048, CY-.128, CZ-.056), (CX+s*.046, CY+.128, CZ-.006), 'plastic_grey', 0); m.bb((CX-.048, CY+s*.128, CZ-.056), (CX+.048, CY+s*.126, CZ-.006), 'plastic_grey', 0)
m.done('lop_box')
# scatola di derivazione nel vano (parete destra)
m = M(); m.bb((.942, 1.22, .66), (.948, 1.48, .94), 'plastic_grey', 0)
for z in (.66, .94): m.bb((.89, 1.22, z-.002), (.948, 1.48, z+.002), 'plastic_grey', .001)
for y in (1.22, 1.48): m.bb((.89, y-.002, .66), (.948, y+.002, .94), 'plastic_grey', .001)
m.cyl(.02, 3.2, (.93, 1.6, .60), 'y', 'plastic_grey', 0, 16); m.cyl(.011, .06, (.93, 1.35, .63), 'z', 'plastic_grey'); m.done('jbox')
m = M(); m.bb((-.006, 0, -.143), (0, .264, .143), 'plastic_grey', .002)
for y in (.02, .244):
    for z in (-.125, .125): m.screw((-.006, y, z), 'x', .008, sgn=-1)
m.box((.001, .06, .1), (-.0065, .15, 0), 'label_warn', 0); m.done('P__JBOX#', None, (.888, 1.218, .80)); empty('mk_jbox', (.940, 1.35, .80))
save('doors')
