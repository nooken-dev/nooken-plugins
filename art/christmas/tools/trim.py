"""Felt, brass and confectionery shared across the miniature village."""

from math import cos, sin
from sculpt import ribbon_loop, bough, piping
from craft import T, box, hoop, lathe, orb, path, place, prism, rod, rot, solid

# Pigments and special surfaces in christmas.gdshader. White vertex paint
# retains the baked contact shadows when the player changes a finish.
DYE, RIBBON, METAL, BULB, WOOD, KNIT, WINDOW, FLAME, STEAM, FLAKE, SPARK, RUG = range(1, 13)
WHITE, SNOW, CREAM = "FFFFFF", "F3FCFF", "FFF0C8"
DARK, OAK, COOKIE = "592D2A", "9E5533", "CF7940"
INK, GOLD, HONEY = "302035", "FFBC47", "FFE595"
FIR, PINE, MINT = "125448", "23805E", "78C898"
RED, ROSE = "CC2942", "FF6974"
BULBS = ("FFF2B0", "FF5865", "66EBC7", "FFBA38", "87C7FF")


def star(at, radius, color=GOLD, tag=METAL, tips=5, inner=.48):
    with place(at):
        prism([(sin(T*i/(2*tips))*radius*r, cos(T*i/(2*tips))*radius*r)
               for i in range(2*tips) for r in [inner if i % 2 else 1]],
              0, radius*.31, color, tag, radius*.058)


def bow(at, size, color=WHITE, tag=RIBBON):
    with place(at, scale=size):
        for s in (-1, 1):
            prism([(0, 0), (.33*s, -.64), (.17*s, -.6), (.09*s, -.74), (-.06*s, -.1)],
                  0, .075, color, tag, .016)
            ribbon_loop(s, color, tag)
            piping([(.09*s, .045, .17), (.23*s, .07, .204),
                    (.382*s, .169, .192), (.469*s, .144, .149)], .009, HONEY, METAL, steps=7)
        orb((0, 0, .12), (.133, .138, .11), color, tag, exponent=.72)


def wreath(at, diameter):
    with place(at, scale=diameter):
        hoop((0, 0, 0), .37, .105, FIR, n=28)
        for i in range(24):
            a = i*T/24
            with place((.37*cos(a), .37*sin(a), 0), rotation=rot("Z", a)):
                for s in (-1, 1):
                    orb((s*.059, 0, .04), (.066, .113, .065),
                        (PINE, FIR, MINT, PINE)[(i+s) % 4], n=7, m=4, rotate=rot("Z", .53*s))
                if i % 3 == 0:
                    orb((0, 0, .125), .047, GOLD, METAL, 8, 5)
                elif i % 3 == 1:
                    for x, y in ((-.045, .014), (.027, .033), (.005, -.04)):
                        orb((x, y, .118), .041, RED, n=7, m=4)
        bow((0, -.309, .117), .46)


def lights(points, r, stride=1):
    path(points, r*.27, FIR, n=5)
    for i, (x, y, z) in enumerate(points[::stride]):
        rod((x, y, z), (x, y-r*.8, z), .49*r, GOLD, METAL, n=6)
        orb((x, y-r*1.3, z), (r, 1.21*r, r), BULBS[i % 5], BULB, 8, 5, motion=i*.69)


def candy(at, size, angle=0):
    with place(at, scale=size, rotation=rot("Z", angle)):
        # Sweep the hook and stem as one piece. Store unwrapped helical
        # distance so both widths of peppermint stripe follow the bend.
        spine = [(0, .05, 0, 0), (0, .83, 0, .78)]
        for j in range(1, 19):
            a = T*j/32
            spine.append((.141*(1-cos(a)), .83+.141*sin(a), a, .78+.141*a))
        vertices, phase, faces = [], [], []
        sides = 14
        for k, (x, y, angle, length) in enumerate(spine):
            for i in range(sides+1):
                u = T*i/sides
                r = .052*cos(u)
                if k and i:
                    a = len(vertices)
                    faces.append((a-sides-2, a-1, a, a-sides-1))
                vertices.append((x+r*cos(angle), y-r*sin(angle), .052*sin(u)))
                phase.append(length/.168+i/sides)
        solid(vertices, faces, WHITE, 15, smooth=True, motion=phase)
        for x, y, _, _ in (spine[0], spine[-1]):
            orb((x, y, 0), .052, RED, n=14, m=6)


def gift(at, size, color, tag, band, band_tag=METAL):
    x, y, z = size
    with place(at):
        box((0, y*.47, 0), (x*.95, y*.94, z*.95), color, tag, .028)
        box((0, y*.885, 0), (x, y*.23, z), color, tag, .017)
        for dx, dz in ((x+.009, z*.16), (x*.16, z+.009)):
            box((0, y*.5, 0), (dx, y+.012, dz), band, band_tag, .009)
        if x > .26:
            for s in (-1, 1):
                for side in (-1, 1):
                    with place((s*x*.284, y*.42, side*z*.48), turn=0 if side > 0 else T/2):
                        star((0, 0, 0), min(y,x)*.113, HONEY, METAL, 4, .38)
        with place((0, y+.028, 0), rotation=rot("X", -1.15)):
            bow((0, 0, 0), x*.61, band, band_tag)


def spruce(tiny=False):
    # Deeply scalloped skirts. Each bough curves up at the tip, and the
    # upper skirt overlaps the thinner part of the layer below.
    lathe((0, 0, 0), [(0, .3), (.05, .35), (.39, .41), (.46, .42)], WHITE, RIBBON)
    for h in (.082, .37):
        hoop((0, h, 0), .345+h*.16, .024, GOLD, METAL, plane="y")
    rod((0, .39, 0), (0, 2.8, 0), .13, OAK, WOOD)
    for j, (r, y, h, c) in enumerate([(.91, .61, .98, FIR), (.755, 1.16, .98, "156956"),
                                        (.58, 1.68, .89, PINE), (.414, 2.15, .77, "31916D")]):
        lathe((0, y, 0), [(-.1, r*.69), (0, r), (.09, r*.92), (h, .035)], c, n=18)
        bough(r, y, h, c, j, tiny)
        count = 9 if tiny else 14-j
        for i in range(count):
            a = (i+.43*j)*T/count
            with place((0, y, 0), turn=a):
                if not tiny or i % 2 == 0:
                    yy = .11 if i % 2 else -.058
                    rod((0, yy, r*1.013), (0, yy+.071, r*.968), .029, GOLD, METAL, n=6)
                    orb((0, yy-.041, r*1.013), .081 if j < 2 else .064,
                        WHITE if i % 3 else GOLD, RIBBON if i % 3 else METAL, n=10, m=6)
        curve = []
        for i in range(41):
            a = i*T/40
            dy = .288+.076*cos(5*a+j*2)
            radius = r*(1.04-dy/h)+.062
            curve.append((sin(a)*radius, y+dy, cos(a)*radius))
        lights(curve, .043, 4 if tiny else 2)
        if not tiny:
            # A loose twisted gold cord sits below the strand of lights.
            path([(x*1.044, yy-.118, z*1.044) for x, yy, z in curve], .014, GOLD, METAL, n=6)
            for k in range(5-j):
                with place((0,y,0), turn=(k+.5)*T/(5-j)+j*.27):
                    star((0,.238,r*.843+.055), .087, HONEY, METAL)

    rod((0, 2.74, 0), (0, 3.01, 0), .036, GOLD, METAL)
    star((0, 3.01, 0), .24, GOLD, BULB)
    star((0, 3.01, .043), .149, HONEY, METAL)
    if not tiny:
        bow((0, 2.616, .226), .409)
