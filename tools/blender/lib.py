"""Piccola libreria di modellazione: si ragiona in coordinate Godot (Y in alto), metri."""
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'models')
AX = {'x': Matrix.Rotation(-math.pi/2, 4, 'Z'), 'y': Matrix.Identity(4), 'z': Matrix.Rotation(math.pi/2, 4, 'X')}
def rot(rx=0, ry=0, rz=0):
    return Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Rotation(math.radians(rz), 4, 'Z')
def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)
def g2b(v): return (v[0], -v[2], v[1])

class M:
    """Accumula primitive in un'unica mesh multi-materiale."""
    def __init__(s): s.bm = bmesh.new(); s.mats = []
    def _mi(s, m):
        if m not in s.mats: s.mats.append(m)
        return s.mats.index(m)
    def _merge(s, b, m, xf):
        i = s._mi(m)
        for f in b.faces: f.material_index = i; f.smooth = True
        b.transform(xf)
        me = bpy.data.meshes.new('t'); b.to_mesh(me); b.free(); s.bm.from_mesh(me); bpy.data.meshes.remove(me)
        return s
    def box(s, size, at, m, bev=0.002, r=None, seg=2):
        b = bmesh.new(); bmesh.ops.create_cube(b, size=1.0)
        b.transform(Matrix.Diagonal((*size, 1)))
        bev = min(bev, min(size)*0.45)
        if bev > 0: bmesh.ops.bevel(b, geom=list(b.edges), offset=bev, segments=seg, profile=0.5, affect='EDGES')
        return s._merge(b, m, Matrix.Translation(at) @ (r or Matrix.Identity(4)))
    def bb(s, a, c, m, bev=0.002):
        """box da spigolo a spigolo"""
        return s.box([abs(c[i]-a[i]) for i in range(3)], [(a[i]+c[i])/2 for i in range(3)], m, bev)
    def lathe(s, prof, at, ax, m, seg=40, r=None):
        """profilo [(raggio, quota)] lungo l'asse ax"""
        b = bmesh.new(); rings = []
        for (rr, h) in prof:
            if rr < 1e-6: rings.append([b.verts.new((0, h, 0))])
            else: rings.append([b.verts.new((rr*math.cos(2*math.pi*k/seg), h, rr*math.sin(2*math.pi*k/seg))) for k in range(seg)])
        for p, q in zip(rings, rings[1:]):
            for k in range(seg):
                n = (k+1) % seg
                if len(p) == 1 and len(q) == 1: continue
                if len(p) == 1: b.faces.new((p[0], q[k], q[n]))
                elif len(q) == 1: b.faces.new((p[k], q[0], p[n]))
                else: b.faces.new((p[k], q[k], q[n], p[n]))
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        return s._merge(b, m, Matrix.Translation(at) @ (r or Matrix.Identity(4)) @ AX[ax])
    def cyl(s, rad, h, at, ax, m, bev=0.002, seg=32, r2=None, r=None):
        r2 = rad if r2 is None else r2; bev = min(bev, h*0.45, rad*0.45)
        p = [(0, -h/2), (rad-bev, -h/2), (rad, -h/2+bev), (r2, h/2-bev), (r2-bev, h/2), (0, h/2)]
        return s.lathe(p, at, ax, m, seg, r)
    def ring(s, ro, ri, h, at, ax, m, bev=0.002, seg=40, r=None):
        p = [(ri, -h/2), (ro-bev, -h/2), (ro, -h/2+bev), (ro, h/2-bev), (ro-bev, h/2), (ri, h/2), (ri, -h/2)]
        return s.lathe(p, at, ax, m, seg, r)
    def sphere(s, rad, at, m, seg=20, sc=(1, 1, 1)):
        n = 10; return s._merge(_uv(rad, seg, n), m, Matrix.Translation(at) @ Matrix.Diagonal((*sc, 1)))
    def torus(s, R, rr, at, ax, m, seg=40, n=12):
        p = [(R + rr*math.cos(2*math.pi*k/n), rr*math.sin(2*math.pi*k/n)) for k in range(n+1)]
        return s.lathe(p, at, ax, m, seg)
    def tube(s, pts, rad, m, seg=10):
        pts = [Vector(p) for p in pts]; b = bmesh.new(); rings = []
        up = None
        for i, p in enumerate(pts):
            d = (pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]).normalized()
            if up is None: up = d.orthogonal().normalized()
            up = (up - d*up.dot(d)).normalized(); sd = d.cross(up)
            rings.append([b.verts.new(p + (up*math.cos(2*math.pi*k/seg) + sd*math.sin(2*math.pi*k/seg))*rad) for k in range(seg)])
        for p, q in zip(rings, rings[1:]):
            for k in range(seg): b.faces.new((p[k], q[k], q[(k+1) % seg], p[(k+1) % seg]))
        b.faces.new(rings[0]); b.faces.new(rings[-1][::-1]); bmesh.ops.recalc_face_normals(b, faces=b.faces)
        return s._merge(b, m, Matrix.Identity(4))
    def prism(s, poly, h, at, ax, m, bev=0.0, r=None):
        """poligono (u,v) estruso lungo ax. ax x:(z,y) y:(x,z) z:(x,y)"""
        b = bmesh.new(); f = {'x': lambda u, v, w: (w, v, u), 'y': lambda u, v, w: (u, w, v), 'z': lambda u, v, w: (u, v, w)}[ax]
        lo = [b.verts.new(f(u, v, -h/2)) for u, v in poly]; hi = [b.verts.new(f(u, v, h/2)) for u, v in poly]
        b.faces.new(lo); b.faces.new(hi); n = len(poly)
        for k in range(n): b.faces.new((lo[k], lo[(k+1) % n], hi[(k+1) % n], hi[k]))
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        if bev: bmesh.ops.bevel(b, geom=list(b.edges), offset=bev, segments=2, profile=0.5, affect='EDGES')
        return s._merge(b, m, Matrix.Translation(at) @ (r or Matrix.Identity(4)))
    def bolt(s, at, ax='y', d=0.012, m='steel', L=0.008, sgn=1):
        """testa esagonale con rondella"""
        off = {'x': (1, 0, 0), 'y': (0, 1, 0), 'z': (0, 0, 1)}[ax]
        a2 = [at[i] + off[i]*sgn*L*0.65 for i in range(3)]; a1 = [at[i] + off[i]*sgn*0.001 for i in range(3)]
        s.cyl(d*1.15, 0.002, a1, ax, m, 0.0005, 16); s.cyl(d*0.9, L, a2, ax, m, 0.001, 6); return s
    def screw(s, at, ax='z', d=0.006, m='steel', sgn=1):
        off = {'x': (1, 0, 0), 'y': (0, 1, 0), 'z': (0, 0, 1)}[ax]
        s.cyl(d/2, 0.003, [at[i]+off[i]*sgn*0.001 for i in range(3)], ax, m, 0.0008, 14)
        sz = {'x': (0.0012, d*0.75, 0.001), 'y': (d*0.75, 0.0012, 0.001), 'z': (d*0.75, 0.001, 0.0012)}[ax]
        s.box(sz, [at[i]+off[i]*sgn*0.0023 for i in range(3)], 'plastic_black', 0); return s
    def done(s, name, parent=None, pos=(0, 0, 0), angle=32):
        me = bpy.data.meshes.new(name)
        s.bm.transform(Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))))
        s.bm.to_mesh(me); s.bm.free()
        for m in s.mats: me.materials.append(mat(m))
        me.set_sharp_from_angle(angle=math.radians(angle))
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        o.location = g2b(pos)
        if parent: o.parent = parent
        return o
def _uv(rad, seg, n):
    b = bmesh.new(); bmesh.ops.create_uvsphere(b, u_segments=seg, v_segments=n, radius=rad); return b
def empty(name, pos=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(o); o.location = g2b(pos)
    if parent: o.parent = parent
    return o
def clone(o, name, pos, parent=None):
    c = bpy.data.objects.new(name, o.data); bpy.context.scene.collection.objects.link(c); c.location = g2b(pos)
    if parent: c.parent = parent
    return c
def save(n, uv=False):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, n + '.glb'), export_format='GLB', export_apply=False, export_texcoords=uv,
        export_yup=True, export_animations=False, export_materials='EXPORT', export_tangents=False)
    t = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
    print('SALVATO', n, len(bpy.data.objects), 'oggetti', t, 'facce')
def arc(c, r, a0, a1, n, plane='xy'):
    out = []
    for k in range(n+1):
        a = math.radians(a0 + (a1-a0)*k/n); u, v = r*math.cos(a), r*math.sin(a)
        out.append({'xy': (c[0]+u, c[1]+v, c[2]), 'zy': (c[0], c[1]+v, c[2]+u), 'xz': (c[0]+u, c[1], c[2]+v)}[plane])
    return out
