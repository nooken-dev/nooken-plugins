"""Blender subdivision cages, tailored fabric, snow and hand-piped trim."""

from math import cos, sin, pi, sqrt
import bpy
from craft import T, V, solid, tint, path, orb, place, rot, rand


def smooth_cage(points, faces, pigment, tag=0, level=1):
    """Evaluate Catmull-Clark in Blender and pass the limit surface to the AO bake."""
    cage = bpy.data.meshes.new("Tailoring")
    cage.from_pydata(points, [], faces)
    obj = bpy.data.objects.new("Pinning", cage)
    bpy.context.scene.collection.objects.link(obj)
    sub = obj.modifiers.new("Round the seams", "SUBSURF")
    sub.levels = level
    sub.render_levels = level
    try:
        mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        solid([v.co.copy() for v in mesh.vertices], [list(f.vertices) for f in mesh.polygons],
              pigment, tag, smooth=True)
    finally:
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.meshes.remove(cage)


def rings(rows, color, tag=0, level=1):
    n = len(rows[0])
    pts = [p for row in rows for p in row]
    faces = [(j+i, j+(i+1) % n, j+(i+1) % n+n, j+i+n)
             for j in range(0, len(pts)-n, n) for i in range(n)]
    faces.extend([list(range(n)), list(range(len(pts)-n, len(pts)))])
    smooth_cage(pts, faces, color, tag, level)


def piping(control, radius, color, tag=0, sides=7, steps=6):
    # Cubic Bezier strokes share endpoints between sections.
    v = list(map(V, control))
    curve = []
    for i in range(0, len(v)-3, 3):
        a, b, c, d = v[i:i+4]
        for j in range(steps):
            t = j/steps
            u = 1-t
            curve.append(a*u**3 + b*(3*t*u*u) + c*(3*u*t*t) + d*t**3)
    path(curve+[v[-1]], radius, color, tag, sides)


def ribbon_loop(side, color, tag):
    # Fold back under the knot. The two hems curl in opposite directions.
    loops = []
    for x, y, z, width, slope in [
        (.026, .016, .14, .042, .6), (.19, .045, .19, .123, .22),
        (.46, .104, .181, .185, .13), (.537, .133, .132, .187, -.04),
        (.521, .142, -.024, .194, -.35), (.423, .13, -.089, .172, -.2),
        (.22, .054, -.051, .113, .03), (.019, .01, .069, .053, .32),
    ]:
        loops.append([(side*x, y+dy*width, z+dy*width*slope+dz)
                      for dy, dz in [(-1, -.016), (0, .033), (1, -.016), (1, .016), (0, .061), (-1, .016)]])
    rings(loops, color, tag, 1)


def bough(radius, base, height, shade, index, tiny):
    # Overlapping sprays descend as they spread, then turn up at the tips.
    count = 9 if tiny else 13-index
    for layer in range(2):
        for k in range(count):
            a = (k+.41*index+.5*layer)*T/count
            r = radius*rand(.94, 1.057)*(1-.265*layer)
            dy = rand(-.047, .057)
            w = r*3.78/count
            with place((0, base+dy+.222*height*layer, 0), turn=a):
                rows = []
                for z, y, width, thickness in [(.16, .57, .27, .053), (.38, .378, .78, .131),
                                                 (.71, .124, 1.08, .147), (.93, -.031, .9, .101),
                                                 (1.022, -.072, .53, .058), (1.06, -.033, .049, .017)]:
                    rows.append([(w*width*cos(u), y*height+thickness*sin(u), r*z)
                                 for u in (i*T/7 for i in range(7))])
                rings(rows, tint(shade, rand(.77, 1.29)), 13)
                if layer == 0 and (tiny or (index+k) % 3 != 1):
                    cap = [[(x*.916, y+.064, z*.993) for x,y,z in row] for row in rows[1:]]
                    rings(cap, "F3FCFF")
                if not tiny and layer == 0:
                    for s in (-1, 1):
                        path([(s*.17*w, .097, r*.738), (s*.68*w, -.018, r*.956),
                              (s*.83*w, -.067, r*1.032)], [.079, .056, .009], shade, 13, n=6)


def drift(length, radius, dz, seed=0):
    # A continuous soft lip, scalloped around the eaves with irregular drops.
    n = max(8,int(length*6))
    rows = []
    for i in range(n+1):
        t = i/n
        a = seed + t*length
        bulge = .89 + .13*sin(a*7.4) + .073*sin(a*13.1)
        melt = max(0., sin(a*10.26))**3 * (.127+.082*cos(a*5.4))
        end = .37 if i in (0,n) else 1.
        rows.append([((t-.5)*length, radius*bulge*sin(u)*end-melt*max(0., -sin(u))**2,
                      dz+radius*bulge*cos(u)*end) for u in (k*T/8 for k in range(8))])
    rings(rows, "F6FCFF")


def plush_back(width, height, tag):
    # Dimple the upholstery into a diamond of gathered velvet around each tack.
    n = 44 if width > 1 else 26
    m = 16
    tacks = [((i-1)*.18 if width < 1 else (i-3)*.229, .759+.072*(i % 2))
             for i in range(3 if width < 1 else 7)]
    pts = []
    faces = []
    for j in range(m+1):
        for i in range(n+1):
            u, v = i/n, j/m
            x = (u-.5)*(width-.11)
            y = .474+v*(height-.534)
            z = -.207-(y-.74)*.1+.081*(sin(pi*u)*sin(pi*v))**.43
            for bx, by in tacks:
                dx, dy = abs(x-bx), abs(y-by)
                d = sqrt(dx*dx+dy*dy)
                z -= .058*max(0.,1.-d/.114)**1.7+.015*max(0.,1.-abs(dx-dy)/.027)*max(0.,1.-d/.17)
            pts.append((x,y,z))
            if i < n and j < m:
                p = j*(n+1)+i
                faces.append((p, p+1, p+n+2, p+n+1))
    # Close the back so Blender can consistently orient the front normals.
    rim = (list(range(n)) + [j*(n+1)+n for j in range(m)] +
           list(range(m*(n+1)+n,m*(n+1),-1)) + [j*(n+1) for j in range(m,0,-1)])
    center = len(pts)
    pts.append((0.,height*.65,-.378))
    faces.extend((rim[i-1],rim[i],center) for i in range(len(rim)))
    solid(pts, faces, "FFFFFF", tag, smooth=True)
    pts.pop()
    for edge in (pts[:n+1], pts[-n-1:], pts[::n+1], pts[n::n+1]):
        path(edge, .011, "FFD08F", n=6)
    for x, y in tacks:
        orb((x,y,-.171), (.026,.026,.023), "FDBC52", 3)


def velvet_pillow(at, size, tilt, tag):
    with place(at, scale=size, rotation=rot("Z", tilt) @ rot("X", -.23)):
        rows = []
        for z, r in ((-.22,.27), (-.172,.844), (-.085,.986), (0.,1.), (.085,.986), (.172,.844), (.223,.27)):
            rows.append([(x*r,y*r,z) for x,y in [(-.53,-.53), (0,-.417), (.53,-.53), (.417,0),
                                                 (.53,.53), (0,.417), (-.53,.53), (-.417,0)]])
        rings(rows, "FFFFFF", tag, 2)
        # Trace the cubic limit curve through the centre of the seam.
        hem = []
        for i in range(8):
            a, b, c, d = (V(rows[3][(i+j) % 8]) for j in (-1, 0, 1, 2))
            for k in range(4):
                t = k/4
                hem.append((a*(1-t)**3 + b*(4-6*t*t+3*t**3) +
                            c*(1+3*t+3*t*t-3*t**3) + d*t**3) / 6)
        path(hem, .016, "FFDB8D", n=6, close=True)
        for i in range(6):
            with place((0, 0, 0), rotation=rot("Z", T*i/6)):
                path([(0, 0, .227), (0, .14, .218), (0,.271,.192)], .016, "FFF1CD", n=6)
                path([(-.067,.193,.207), (0,.138,.218), (.067,.193,.207)], .013, "FFF1CD", n=6)
