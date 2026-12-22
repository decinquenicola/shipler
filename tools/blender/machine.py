import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from lib import *
# Origine: pavimento sala macchina sopra l'asse del vano (y=0 -> quota 20.0)
start(); SY, SZ = 0.78, -0.11; WX = 0.44; WY = SY-0.245
g = 'paint_machine'
# --- telaio
m = M()
for x in (-0.36, 0.62):
    for z in (-1.0, 0.85): m.box((0.22, 0.12, 0.3), (x, 0.06, z), 'concrete', 0.006)
    for z in (-1.0, 0.85): m.box((0.16, 0.03, 0.18), (x, 0.135, z), 'rubber', 0.004)
    m.box((0.12, 0.012, 2.1), (x, 0.156, -0.07), 'paint_black', 0.003); m.box((0.12, 0.012, 2.1), (x, 0.334, -0.07), 'paint_black', 0.003)
    m.box((0.01, 0.18, 2.1), (x, 0.245, -0.07), 'paint_black', 0.002)
for z in (-0.72, 0.62): m.box((0.98, 0.1, 0.06), (0.13, 0.25, z), 'paint_black', 0.004)
m.box((0.62, 0.02, 1.35), (0.44, 0.35, 0.14), 'paint_black', 0.004)
m.box((0.2, 0.02, 0.3), (-0.33, 0.35, SZ), 'paint_black', 0.004)
m.done('frame')
# --- riduttore
m = M()
m.cyl(0.245, 0.17, (WX, SY, SZ), 'x', g, 0.02, 56)
for sg in (-1, 1):
    m.cyl(0.15, 0.03, (WX+sg*0.098, SY, SZ), 'x', g, 0.006, 40); m.cyl(0.085, 0.05, (WX+sg*0.12, SY, SZ), 'x', g, 0.006, 32)
    for k in range(8):
        a = math.pi*k/4; m.bolt((WX+sg*0.113, SY+0.125*math.cos(a), SZ+0.125*math.sin(a)), 'x', 0.011, sgn=sg)
    for k in range(12):
        a = math.pi*k/6+.13; m.bolt((WX+sg*0.085, SY+0.222*math.cos(a), SZ+0.222*math.sin(a)), 'x', 0.009, sgn=sg)
for k in range(5): m.box((0.176, 0.02, 0.5-0.03*k), (WX, SY+0.03+k*0.045, SZ), g, 0.005)
m.cyl(0.1, 0.56, (WX, WY, SZ), 'z', g, 0.012, 40)
for z in (SZ-0.28, SZ+0.28):
    m.cyl(0.118, 0.03, (WX, WY, z), 'z', g, 0.005, 40)
    for k in range(6):
        a = math.pi*k/3; m.bolt((WX+0.1*math.cos(a), WY+0.1*math.sin(a), z+(0.015 if z > SZ else -0.015)), 'z', 0.009, sgn=1 if z > SZ else -1)
m.box((0.34, 0.16, 0.4), (WX, 0.45, SZ), g, 0.02)
m.box((0.42, 0.035, 0.46), (WX, 0.378, SZ), g, 0.008)
m.cyl(0.02, 0.05, (WX, SY+0.262, SZ), 'y', 'brass', 0.003, 6)
m.done('P__GEAR')
m = M(); m.cyl(0.024, 0.012, (0, 0, 0), 'x', 'brass', 0.003, 24); m.cyl(0.017, 0.004, (0.006, 0, 0), 'x', 'oilglass', 0.001, 24); m.done('P__GEAR___2', None, (WX+0.176, 0.47, SZ+0.05))
# --- albero lento e supporto esterno
m = M(); m.cyl(0.042, 0.66, (0, 0, 0), 'x', 'steel', 0.004, 32); m.cyl(0.055, 0.03, (-0.19, 0, 0), 'x', 'steel', 0.004); m.done('P__SHAFT', None, (0.06, SY, SZ))
m = M(); m.prism([(-0.16, 0.36), (0.16, 0.36), (0.16, 0.39), (0.085, 0.42), (0.085, SY), (0.06, SY+0.07), (0, SY+0.09), (-0.06, SY+0.07), (-0.085, SY), (-0.085, 0.42), (-0.16, 0.39)], 0.09, (-0.24, 0, SZ), 'x', g, 0.006)
m.cyl(0.06, 0.11, (-0.24, SY, SZ), 'x', g, 0.006); m.sphere(0.008, (-0.24, SY+0.095, SZ), 'brass'); m.done('bearing')
# --- puleggia (ruota): 5 gole
R = 0.26; w = 0.15; p = [(0.05, -0.05), (0.075, -0.05), (0.08, -0.02), (0.2, -0.012), (0.21, -w/2), (R+0.012, -w/2)]
for k in range(5):
    c = -0.052+0.026*k; p += [(R+0.012, c-0.0085), (R-0.004, c-0.004), (R-0.004, c+0.004), (R+0.012, c+0.0085)]
p += [(R+0.012, w/2), (0.21, w/2), (0.2, 0.012), (0.08, 0.02), (0.075, 0.05), (0.05, 0.05)]
m = M(); m.lathe(p, (0, 0, 0), 'x', 'paint_yellow', 72)
for k in range(6):
    a = math.pi*k/3; m.cyl(0.028, 0.028, (0, 0.14*math.cos(a), 0.14*math.sin(a)), 'x', 'plastic_black', 0.002, 24)
    m.bolt((-0.05, 0.062*math.cos(a+.5), 0.062*math.sin(a+.5)), 'x', 0.009, sgn=-1)
m.box((0.002, 0.05, 0.02), (-w/2-0.001, 0.235, 0), 'paint_red', 0)
m.done('P__SHEAVE', None, (0, SY, SZ))
# deviatrice
r = 0.19; p = [(0.03, -0.04), (0.05, -0.04), (0.06, -0.012), (r-0.04, -0.01), (r-0.03, -0.07), (r+0.01, -0.07), (r+0.01, -0.058), (r-0.003, -0.055), (r-0.003, 0.055), (r+0.01, 0.058), (r+0.01, 0.07), (r-0.03, 0.07), (r-0.04, 0.01), (0.06, 0.012), (0.05, 0.04), (0.03, 0.04)]
m = M(); m.lathe(p, (0, 0, 0), 'x', 'paint_yellow', 56); m.done('deflector', None, (0, 0.2, -0.69))
m = M(); m.cyl(0.025, 1.0, (0.13, 0.2, -0.69), 'x', 'steel'); m.done('deflector_axle')
# --- freno: tamburo rotante, ganasce, molle, bobina
BZ = SZ+0.42
m = M(); m.cyl(0.115, 0.11, (0, 0, 0), 'z', 'steelworn', 0.004, 48); m.cyl(0.05, 0.2, (0, 0, 0), 'z', 'steel', 0.003)
for k in range(6): a = math.pi*k/3; m.bolt((0.08*math.cos(a), 0.08*math.sin(a), 0.055), 'z', 0.008)
m.done('drum', None, (WX, WY, BZ))
for i, sx in enumerate((-1, 1)):
    m = M(); a0, a1 = (-48, 48) if sx > 0 else (132, 228)
    out = arc((0, 0, 0), 0.15, a0, a1, 12); inn = arc((0, 0, 0), 0.126, a1, a0, 12); lin = arc((0, 0, 0), 0.126, a0, a1, 12); li2 = arc((0, 0, 0), 0.117, a1, a0, 12)
    m.prism([(q[0], q[1]) for q in out+inn], 0.09, (0, 0, 0), 'z', 'paint_red', 0.002)
    m.prism([(q[0], q[1]) for q in lin+li2], 0.086, (0, 0, 0), 'z', 'plastic_brown')
    m.box((0.03, 0.36, 0.05), (sx*0.165, 0.055, 0), 'paint_red', 0.005); m.cyl(0.014, 0.075, (sx*0.165, -0.11, 0), 'z', 'steel')
    m.done('P__BRK___%d' % (i+2), None, (WX, WY, BZ))
m = M(); m.cyl(0.008, 0.46, (0, 0, 0), 'x', 'steel', 0.001, 16)
for sx in (-1, 1):
    n = 9; pts = [(sx*(0.19+0.05*k/(n*10)), 0.02*math.cos(2*math.pi*k/10), 0.02*math.sin(2*math.pi*k/10)) for k in range(n*10+1)]
    m.tube(pts, 0.0032, 'steel', 7); m.cyl(0.024, 0.004, (sx*0.187, 0, 0), 'x', 'steel'); m.cyl(0.024, 0.004, (sx*0.243, 0, 0), 'x', 'steel'); m.cyl(0.013, 0.012, (sx*0.252, 0, 0), 'x', 'brass', 0.001, 6)
m.done('P__BRK', None, (WX, WY+0.215, BZ))
m = M(); m.box((0.2, 0.09, 0.09), (0, 0, 0), 'paint_black', 0.012); m.cyl(0.036, 0.24, (0, 0, 0), 'x', 'steel', 0.004)
for k in range(6): m.box((0.006, 0.096, 0.096), (-0.07+k*0.028, 0, 0), 'paint_black', 0.002)
m.done('P__BCOIL', None, (WX, WY+0.29, BZ))
m = M(); m.box((0.05, 0.18, 0.08), (WX-0.165, 0.43, BZ), g, 0.006); m.box((0.05, 0.18, 0.08), (WX+0.165, 0.43, BZ), g, 0.006); m.done('brake_base')
m = M(); m.cyl(0.012, 0.03, (0, 0, 0), 'z', 'steel'); m.box((0.02, 0.30, 0.012), (0, 0.15, 0), 'paint_red', 0.003); m.cyl(0.016, 0.12, (0, 0.34, 0), 'y', 'plastic_red', 0.006); m.done('P__BLEV', None, (WX-0.05, WY+0.33, BZ+0.055))
m = M(); m.box((0.03, 0.045, 0.025), (0, 0, 0), 'plastic_grey', 0.003); m.cyl(0.004, 0.03, (-0.02, 0.008, 0), 'x', 'steel'); m.done('P__KB', None, (WX+0.235, WY+0.14, BZ+0.03))
# --- motore
MZ = BZ+0.30; L = 0.4
m = M(); prof = []
m.cyl(0.128, L, (0, 0, 0), 'z', 'paint_motor', 0.006, 56)
for k in range(44):
    a = 2*math.pi*k/44
    if 0.32*math.pi < a < 0.68*math.pi or abs(a-1.5*math.pi) < 0.55: continue
    m.box((0.022, 0.0035, L-0.05), (0.137*math.cos(a), 0.137*math.sin(a), 0), 'paint_motor', 0.001, Matrix.Rotation(a, 4, 'Z'))
for z in (-L/2, L/2): m.cyl(0.146, 0.035, (0, 0, z), 'z', 'paint_motor', 0.007, 56)
m.cyl(0.14, 0.07, (0, 0, L/2+0.05), 'z', 'paint_motor', 0.02, 56)
for k in range(5): m.torus(0.03+k*0.021, 0.0025, (0, 0, L/2+0.086), 'z', 'plastic_black', 40, 6)
for sx in (-1, 1): m.box((0.07, 0.025, L-0.08), (sx*0.12, -0.152, 0), 'paint_motor', 0.005); m.box((0.02, 0.07, L-0.1), (sx*0.1, -0.12, 0), 'paint_motor', 0.004)
m.box((0.11, 0.055, 0.002), (0, 0.0, 0), 'steel', 0)
m.done('P__MOTOR', None, (WX, WY, MZ))
m = M(); m.box((0.36, 0.025, L), (WX, 0.372, MZ), g, 0.004); m.done('motor_pad')
m = M(); m.box((0.13, 0.07, 0.13), (WX, WY+0.168, MZ), 'paint_motor', 0.008); m.done('motor_box')
m = M(); m.box((0.09, 0.045, 0.003), (0, 0, 0), 'steel', 0.0005); m.done('nameplate', None, (WX+0.0, 0.42, SZ+0.202))
# volantino
m = M(); m.torus(0.155, 0.014, (0, 0, 0), 'z', 'paint_yellow', 56, 14); m.cyl(0.035, 0.05, (0, 0, 0), 'z', 'paint_yellow', 0.005); m.cyl(0.02, 0.1, (0, 0, -0.05), 'z', 'steel')
for k in range(4): a = math.pi*k/2; m.cyl(0.011, 0.13, (0.085*math.cos(a), 0.085*math.sin(a), 0), 'x', 'paint_yellow', 0.002, 16, r=Matrix.Rotation(a, 4, 'Z'))
m.cyl(0.013, 0.07, (0.155, 0, 0.045), 'z', 'plastic_black', 0.005); m.done('P__WHEEL', None, (WX, WY, MZ+0.40))
# encoder
m = M(); m.cyl(0.034, 0.05, (0, 0, 0), 'z', 'plastic_black', 0.004); m.cyl(0.042, 0.01, (0, 0, 0.03), 'z', 'alu'); m.done('P__ENC', None, (WX, WY, SZ-0.345))
# termistore: pastiglia sulla morsettiera
m = M(); m.box((0.02, 0.012, 0.03), (0, 0, 0), 'plastic_red', 0.002); m.done('P__KTHM', None, (WX+0.075, WY+0.21, MZ+0.03))
# bulloni basamento
for i, (x, z) in enumerate(((WX-0.18, SZ-0.2), (WX+0.18, SZ-0.2), (WX-0.18, SZ+0.2), (WX+0.18, SZ+0.2))):
    m = M(); m.cyl(0.026, 0.004, (0, 0, 0), 'y', 'steel'); m.cyl(0.018, 0.016, (0, 0.01, 0), 'y', 'steel', 0.002, 6); m.cyl(0.01, 0.03, (0, 0.024, 0), 'y', 'steelworn', 0.002, 16); m.done('P__BOLT%d' % i, None, (x, 0.398, z))
# --- limitatore di velocita'
GX, GZ, GY = -0.80, -0.40, 0.42
m = M(); m.box((0.2, 0.015, 0.36), (GX, 0.0075, GZ), 'paint_black', 0.003)
for x in (-0.06, 0.06): m.prism([(-0.15, 0.015), (0.15, 0.015), (0.05, GY+0.05), (-0.05, GY+0.05)], 0.008, (GX+x, 0, GZ), 'x', 'paint_blue', 0.002)
m.done('P__GOV___2')
m = M(); p = [(0.02, -0.02), (0.035, -0.02), (0.04, -0.008), (0.115, -0.008), (0.125, -0.016), (0.156, -0.016), (0.158, -0.008), (0.147, 0), (0.158, 0.008), (0.156, 0.016), (0.125, 0.016), (0.115, 0.008), (0.04, 0.008), (0.035, 0.02), (0.02, 0.02)]
m.lathe(p, (0, 0, 0), 'x', 'paint_yellow', 56); m.cyl(0.014, 0.15, (0, 0, 0), 'x', 'steel')
for sg in (-1, 1): m.prism([(sg*0.03, 0.02), (sg*0.1, 0.05), (sg*0.115, 0.0), (sg*0.1, -0.05), (sg*0.03, -0.02)], 0.012, (0.02, 0, 0), 'x', 'steel', 0.002); m.cyl(0.008, 0.02, (0.03, 0, sg*0.05), 'x', 'brass')
m.done('P__GOV', None, (GX, GY, GZ))
m = M(); m.box((0.035, 0.07, 0.05), (0, 0, 0), 'plastic_yellow', 0.004); m.cyl(0.006, 0.04, (0, 0.02, -0.04), 'z', 'steel'); m.done('P__KBV', None, (GX+0.09, GY+0.12, GZ+0.15))
# plafoniere e interruttore
for i, (x, z) in enumerate(((0.6, 1.4), (2.3, -0.2))):
    m = M(); m.box((0.12, 0.04, 1.2), (0, 0, 0), 'plastic_grey', 0.01); m.box((0.09, 0.05, 1.14), (0, -0.025, 0), 'lamp_mroom', 0.018); m.done('P__MLAMP%d' % i, None, (x, 2.57, z))
m = M(); m.box((0.012, 0.08, 0.08), (0, 0, 0), 'plastic_white', 0.003); m.box((0.012, 0.05, 0.03), (0.007, 0, 0), 'plastic_white', 0.003, rot(0, 0, 6)); m.done('P__SWM', None, (-1.044, 1.15, 1.32))
save('machine')
