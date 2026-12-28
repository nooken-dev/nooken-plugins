"""Small toys and sweets. All origins sit on the supporting surface."""

from math import pi, sin, cos
from sculpt import piping, rings, ribbon_loop
from craft import T, V, rand, solid, tint, box, hoop, lathe, motion_group, orb, path, place, rod, rot
from trim import (
    WHITE, SNOW, CREAM, DARK, OAK, COOKIE, INK, GOLD, HONEY, FIR, PINE, RED, BULBS,
    DYE, RIBBON, METAL, BULB, WOOD, STEAM, FLAKE, SPARK, bow, candy, gift, spruce, star,
)


def tabletop_fir():
    with place((0, 0, 0), scale=.244):
        spruce(True)


def bauble_stand():
    rod((0, .003, 0), (0, .041, 0), .147, WHITE, DYE, n=24, rounding=.009)
    rod((0, .023, -.063), (0, .614, -.063), .016, GOLD, METAL)
    rod((-.252, .553, 0), (.252, .553, 0), .011, GOLD, METAL)
    rod((0, .55, -.072), (0, .55, 0), .022, GOLD, METAL)
    for s in (-1,1):
        piping([(.02*s,.421,-.063), (.056*s,.572,-.063), (.124*s,.451,0),
                (.161*s,.552,0)],.009,GOLD,METAL)
        orb((.244*s,.553,0),.019,GOLD,METAL)
    star((0, .61, 0), .071)
    for i in range(-1, 2):
        x, y = .193*i, .246+.122*abs(i)
        orb((x, .553, 0), .024, HONEY, METAL)
        with motion_group(-4):
            rod((x, y, 0), (x, .552, 0), .004, GOLD, METAL, n=6)
            rod((x, y+.081, 0), (x, y+.122, 0), .028, GOLD, METAL)
            orb((x, y, 0), (.086, .103, .086), WHITE, RIBBON if i else DYE, 18, 10)
            for h in (-.053, .053):
                hoop((x, y+h, 0), .074, .007, HONEY, METAL, plane="y")
            star((x, y, .086), .043, CREAM, METAL, 6, .36)
            for k in range(8):
                with place((x,y,0),turn=(k+.5)*T/8):
                    for side in (-1,1):
                        orb((0,side*.034,.079),.008,HONEY,METAL,n=6,m=4)


def biscuit():
    # The cutter follows a single continuous outline. Roll the baked edges
    # over several inset rings, then trace the same contour in royal icing.
    half = [
        (0, 472), (60, 472), (105, 429), (105, 376),
        (105, 337), (83, 309), (62, 296),
        (52, 289), (56, 278), (71, 281),
        (94, 286), (121, 303), (143, 309),
        (192, 323), (220, 256), (177, 231),
        (153, 217), (125, 209), (103, 200),
        (89, 194), (85, 184), (92, 167),
        (102, 144), (118, 123), (130, 96),
        (159, 32), (72, 6), (46, 54),
        (18, 105), (16, 119), (0, 119),
    ]
    right = []
    for j in range(0, len(half)-3, 3):
        a, b, c, d = map(V, half[j:j+4])
        for i in range(8):
            t = i/8
            u = 1-t
            right.append((a*u**3 + b*(3*t*u*u) + c*(3*t*t*u) + d*t**3)*.001)
    contour = right + [V((0., .119))] + [V((-x, y)) for x, y in right[:0:-1]]
    n = len(contour)
    inward = []
    for i in range(n):
        x, y = (contour[(i+1) % n]-contour[i-1]).normalized()
        inward.append(V((y, -x)))

    def inset(amount, z):
        return [(*(p+amount*normal), z) for p, normal in zip(contour, inward)]

    rings = [(.010, -.022, 'B25A29'), (.003, -.019, '9F4821'), (0, -.011, 'A54D24'),
             (0, .010, 'AD5023'), (.002, .017, 'C5682E'), (.007, .021, 'DC8942'),
             (.013, .022, 'E69B52')]
    faces = [(j+i, j+(i+1) % n, j+n+(i+1) % n, j+n+i)
             for j in range(0, (len(rings)-1)*n, n) for i in range(n)]
    faces += [list(range(n)), list(range((len(rings)-1)*n, len(rings)*n))]
    solid([p for delta, z, _ in rings for p in inset(delta, z)], faces,
          [tint(c, rand(.951, 1.052)) for _, _, c in rings for _ in contour], 14, smooth=True)
    path(inset(.015, .023), .0049, CREAM, close=True)


def gingerbread():
    # Stand the cookie in a shallow, gilded fluted saucer.
    lathe((0, 0, 0), [(0, .132, .067), (.009, .147, .083), (.024, .163, .097),
                      (.032, .163, .097), (.034, .158, .092), (.026, .141, .074)],
          WHITE, DYE, n=40)
    path([(.161*cos(T*i/40), .033, .095*sin(T*i/40)) for i in range(40)],
         .003, HONEY, METAL, close=True)
    for j in range(24):
        a = T*(j+.5)/24
        orb((.151*cos(a), .021, .087*sin(a)), .004, CREAM, n=6, m=4)
    with motion_group(-8):
        biscuit()
        for s in (-1, 1):
            # Piped scallops on both the cuffs and ankles.
            path([(s*(.123+.021*t+.006*sin(4*pi*t)), .223+.063*t, .024)
                  for t in (i/18 for i in range(19))], .005, CREAM)
            path([(s*(.049+.064*t), .075+.031*t+.007*sin(4*pi*t), .024)
                  for t in (i/18 for i in range(19))], .005, CREAM)
            orb((s*.038, .382, .024), (.013, .015, .006), '411E1B', n=14, m=8)
            orb((s*.038-.004, .387, .030), .0038, SNOW, n=8, m=4)
            orb((s*.057, .355, .023), (.014, .009, .003), 'FF8078')
            orb((s*.037, .35, .025), .0058, CREAM)
        piping([(-.037, .35, .025), (-.027, .322, .025), (.025, .32, .025),
                (.037, .35, .025)], .0052, CREAM, steps=16)
        piping([(-.078, .409, .024), (-.053, .409, .024), (-.05, .44, .024), (-.023, .424, .024),
                (.013, .4, .024), (.016, .445, .024), (.049, .424, .024),
                (.06, .416, .024), (.067, .41, .024), (.078, .409, .024)], .0054, CREAM)
        # Folded bow tie and two glossy candy buttons.
        with place((0, .277, .027), rotation=rot("Z", -.085), scale=.112):
            for side in (-1, 1):
                ribbon_loop(side, WHITE, RIBBON)
            orb((0, 0, .113), (.138, .152, .114), WHITE, RIBBON, exponent=.77)
        for y, tag in ((.211, DYE), (.163, RIBBON)):
            orb((0, y, .024), (.018, .018, .006), CREAM, n=14)
            orb((0, y, .029), (.014, .014, .008), WHITE, tag, n=14)
            orb((-.005, y+.004, .036), .0034, WHITE, n=7, m=4)


def cookie_plate():
    lathe((0, 0, 0), [(0, .166), (.01, .203), (.044, .26), (.052, .256), (.028, .201)], WHITE, DYE, n=36)
    hoop((0, .05, 0), .256, .006, GOLD, METAL, n=36, plane="y")
    for j in range(32):
        with place((0,0,0),turn=j*T/32):
            orb((0,.047,.237),(.011,.007,.011),CREAM,n=7,m=4)
    for i in range(7):
        with place((0, 0, 0), turn=i*T/7):
            with place((0, .032, .159), rotation=rot("X", .128)):
                rod((0, 0, 0), (0, .032, 0), .065, COOKIE, n=16, rounding=.008)
                if i % 2:
                    with place((0, .036, 0), rotation=rot("X", -pi/2)):
                        star((0, 0, 0), .052, CREAM, 0)
                else:
                    hoop((0, .031, 0), .047, .006, CREAM, plane="y")
                    orb((0, .032, 0), (.021, .009, .021), RED)
    for i in range(2):
        rod((0, .028+.031*i, 0), (0, .06+.031*i, 0), .077, DARK, n=16, rounding=.008)
    with place((0, .098, 0), rotation=rot("X", -pi/2)):
        star((0, 0, 0), .058, WHITE, RIBBON)


def holiday_cocoa():
    with place((-.023, 0, 0)):
        lathe((0, 0, 0), [(0, .086), (.007, .092), (.051, .106), (.198, .118), (.207, .107),
                           (.166, .098)], WHITE, RIBBON, n=28)
        hoop((.116, .111, 0), .061, .017, CREAM, n=22)
        hoop((0, .202, 0), .113, .008, CREAM, n=28, plane="y")
        rod((0, .153, 0), (0, .186, 0), .107, DARK, n=28)
        star((0, .109, .112), .056, HONEY, METAL, 8, .39)
        for i in range(5):
            a = i*T/5
            box((.049*cos(a), .202+.012*sin(2*a), .05*sin(a)), (.051, .041, .048),
                CREAM, b=.014, rotate=rot("Y", a))
        # A tapering swirl of whipped cream, chocolate curls and sugar stars.
        path([(.067*(1-i/57)*cos(i*.331), .197+.061*i/51, .067*(1-i/57)*sin(i*.331))
              for i in range(52)], [.021*(1-i/53)**.53 for i in range(52)], CREAM)
        for i in range(12):
            orb((.05*cos(3.5*i),.226+.006*sin(i),.048*sin(3.5*i)),.006,DARK, n=6,m=4)
        for i in range(14):
            with place((0,0,0), turn=(i+.5)*T/14):
                orb((0,.041,.105), .007, HONEY, METAL, n=6,m=4)
        candy((.053, .161, -.064), .161, -.194)
        for i in range(3):
            path([(.009*sin(k*.608), .207+.005*k, .007*cos(k*.608)) for k in range(12)],
                 [.0045*sin(.1+k*.26) for k in range(12)], SNOW, STEAM, n=6, motion=i/3)


def candy_canes():
    lathe((0, 0, 0), [(0, .106), (.04, .126), (.2, .132), (.234, .148), (.249, .145),
                       (.25, .125), (.204, .118)], WHITE, DYE, n=24)
    hoop((0, .243, 0), .141, .011, GOLD, METAL, n=24, plane="y")
    bow((0, .171, .14), .159)
    for i in (-1, 0, 1):
        with place((.046*i, .053, .054 if i == 0 else -.046), turn=pi if i > 0 else 0):
            candy((0, 0, 0), .491 if not i else .464, .242*abs(i))


def snow_globe():
    lathe((0, 0, 0), [(0, .186), (.032, .205), (.062, .172), (.106, .184), (.123, .186)], WHITE, DYE, n=28)
    for y in (.034, .112):
        hoop((0, y, 0), .189, .009, GOLD, METAL, n=28, plane="y")
    orb((0, .126, 0), (.169, .052, .169), SNOW, n=20)
    for x, h in ((-.062, .215), (.067, .148)):
        for i in range(3):
            y = .153+i*h*.242
            rod((x, y, 0), (x, y+h*.54, 0), h*(.36-.054*i), PINE if i == 1 else FIR, top=.004, n=10)
        star((x, .164+h, 0), .033)
    with place((.018, .144, .069)):
        box((0,.035,0),(.096,.076,.086),WHITE,RIBBON,.007)
        for s in (-1,1):
            box((s*.031,.087,0),(.084,.019,.103),SNOW,b=.008,rotate=rot("Z",-s*.573))
            box((s*.029,.045,.044),(.017,.026,.007),HONEY,BULB,.003)
        box((0,.029,.044),(.022,.041,.008), DARK,WOOD,.003)
    for i in range(12):
        with place((0,0,0), turn=i*T/12):
            star((0,.074,.176), .024, HONEY, METAL, 4)
    for i in range(31):
        orb((0, .312, 0), .007 if i % 3 else .011, SNOW, FLAKE, 6, 4, motion=i/31)


def toy_train():
    for r in (.333, .41):
        hoop((0, .029, 0), r, .009, GOLD, METAL, n=48, plane="y")
    for i in range(28):
        with place((0, 0, 0), turn=i*T/28):
            box((0, .013, .372), (.04, .025, .161), OAK, WOOD, .006)
    with motion_group(-5):
        for i in range(4):
            with place((0, 0, 0), turn=-.744*i):
                box((0, .108, .372), (.237, .046, .123), DARK, WOOD)
                for k in (-1, 1):
                    for z in (.302, .442):
                        rod((k*.074, .072, z-.012), (k*.074, .072, z+.012), .036, WHITE, RIBBON, n=12)
                        rod((k*.074, .072, z-.014), (k*.074, .072, z+.014), .014, GOLD, METAL)
                if i:
                    gift((0, .131, .372), (.158, .094, .114), WHITE, RIBBON if i % 2 else DYE, GOLD)
                else:
                    rod((-.025, .179, .372), (.119, .179, .372), .056, WHITE, DYE, n=14)
                    orb((.121, .182, .372), .024, HONEY, BULB)
                    box((-.066, .191, .372), (.103, .145, .115), WHITE, RIBBON)
                    box((-.066, .223, .372), (.061, .058, .119), HONEY, BULB)
                    box((-.066, .27, .372), (.143, .029, .156), DARK)
                    rod((.067, .21, .372), (.067, .291, .372), .024, INK, top=.042)
                    hoop((.067,.288,.372),.041,.006,GOLD,METAL,plane="y")
                    for x in (.0,.083):
                        with place((x,.179,.372), rotation=rot("Y",pi/2)):
                            hoop((0,0,0),.056,.006,GOLD,METAL)
                    for z in (.304,.44):
                        box((-.066,.223,z),(.007,.055,.007),DARK)
                        rod((-.077,.075,z),(.077,.075,z),.009,GOLD,METAL,n=7)
                    star((-.066,.168,.438),.022,HONEY,METAL,4)
    gift((0, .008, 0), (.258, .178, .253), WHITE, DYE, GOLD)


def new_year_stars():
    lathe((0, 0, 0), [(0, .36), (.073, .389), (.109, .316), (.317, .311), (.361, .374)], WHITE, DYE, n=28)
    for y in (.101, .317):
        hoop((0, y, 0), .332, .024, GOLD, METAL, n=28, plane="y")
    for i in range(8):
        with place((0, 0, 0), turn=T*i/8):
            star((0, .206, .324), .083, HONEY)
    for s in (-1, 0, 1):
        with place((s*.143, .301, 0), rotation=rot("Z", -.19*s)):
            rod((0, 0, 0), (0, .516-.129*abs(s), 0), .086, WHITE, RIBBON, n=14)
            rod((0, .422-.129*abs(s), 0), (0, .459-.129*abs(s), 0), .091, GOLD, METAL, n=14)
            star((0, .592-.129*abs(s), 0), .129, HONEY, BULB)
            for j in range(3):
                hoop((0,.056+j*.099,0),.087,.007,HONEY,METAL,n=14,plane="y")
    # The shader launches three volleys from the same local origin. A
    # second smaller bead trails each spark along its ballistic arc.
    for i in range(96):
        for trail in (0, 1):
            orb((0, .863, 0), .026 if trail else .047, BULBS[i % 5], SPARK, 6, 4, motion=i+trail*.25)
