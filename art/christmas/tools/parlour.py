"""Carved runners and upholstery for the Christmas parlour."""

from math import pi, sin, cos
from sculpt import plush_back, velvet_pillow, piping, rings
from craft import T, box, hoop, motion_group, orb, path, place, rod, rot
from trim import (
    WHITE, CREAM, DARK, OAK, COOKIE, INK, GOLD, HONEY, FIR, PINE, RED,
    DYE, RIBBON, METAL, WOOD, KNIT, FLAME, RUG, bow, gift, lights, star,
)


def feet(width, depth, height):
    for s in (-1, 1):
        for k in (-1, 1):
            with place((s*width, 0, k*depth)):
                rod((0, 0, 0), (0, height, 0), .054, DARK, WOOD, top=.079)
                rod((0, .023, 0), (0, .078, 0), .062, GOLD, METAL)
                orb((0, height*.71, 0), (.097, .112, .097), OAK, WOOD)


def upholstery(w, height):
    box((0, .303, 0), (w, .139, .848), WHITE, DYE, .046)
    box((0, .444, .061), (w-.097, .158, .776), CREAM, KNIT, .072, segments=4)
    box((0, .437, .069), (w-.088, .024, .781), GOLD, METAL, .011)
    box((0, height*.5+.164, -.357), (w, height-.32, .225), WHITE, DYE, .107, rot("X", -.108), 4)
    plush_back(w, height, RIBBON)
    for i in range(-int(w*12), int(w*12)+1):
        box((i*.038, .475, .446), (.019, .006, .007), OAK, KNIT, .001)
    for s in (-1, 1):
        box((s*w*.5, .514, 0), (.151, .407, .76), WHITE, DYE, .062)
        rod((s*w*.5, .711, -.342), (s*w*.5, .711, .364), .092, WHITE, RIBBON, rounding=.029)
        star((s*w*.5, .698, .453), .078)


def sleigh_sofa():
    upholstery(1.714, 1.082)
    # Two steam-bent runners curl back at both ends.
    for s in (-1, 1):
        z = s*.36
        path([(x, y, z) for x, y in [(-.893, .316), (-.945, .374), (-1.02, .353),
              (-1.046, .224), (-.968, .1), (-.8, .043), (.8, .043), (.968, .1),
              (1.046, .224), (1.02, .353), (.945, .374), (.893, .316)]], .042, GOLD, METAL, 10)
        for k in (-1, 1):
            rod((k*.713, .057, z), (k*.599, .292, z), .047, OAK, WOOD)
        for k in (-1, 1):
            orb((s*.889, .312, .362*k), .062, HONEY, METAL)
    for s in (-1, 1):
        velvet_pillow((s*.638, .715, -.017), .394, -.19*s, DYE)
        piping([(.03*s,.306,.43),(.38*s,.189,.473),(.49*s,.393,.455),(.771*s,.294,.423)],
               .012, HONEY, METAL)
    bow((0, 1.034, -.132), .29)


def holly_chair():
    feet(.29, .291, .315)
    upholstery(.783, 1.211)
    for s in (-1, 1):
        orb((s*.328, .981, -.298), (.13, .226, .16), WHITE, DYE, rotate=rot("Z", -.28*s))
        orb((s*.086, 1.12, -.18), (.104, .043, .031), PINE, rotate=rot("Z", .37*s))
        orb((s*.026, 1.107, -.151), .04, RED)


def yule_table():
    feet(.773, .36, .67)
    box((0, .554, 0), (1.769, .196, .879), WHITE, DYE, .041)
    box((0, .635, 0), (1.906, .062, 1.), GOLD, METAL, .023)
    box((0, .691, 0), (1.954, .111, 1.029), OAK, WOOD, .036)
    box((0, .744, 0), (.604, .011, 1.04), WHITE, RIBBON, .005)
    for s in (-1, 1):
        box((0, .581, s*.513), (.604, .319, .015), WHITE, RIBBON, .007)
        for k in (-1, 1):
            box((.246*k, .748, 0), (.024, .006, 1.04), HONEY)
            box((.246*k, .581, s*.522), (.024, .311, .006), HONEY)
        star((0, .569, s*.529), .114, HONEY, METAL, 8, .35)
        for i in range(-3,4):
            box((i*.068,.712,s*.523),(.026,.026,.009),CREAM,b=.003,rotate=rot("Z",pi/4))
        for i in range(12):
            for k in (-1,1):
                box((k*.271,.751,i*.085-.477),(.015,.004,.041),CREAM,b=.001)
        for i in range(-5, 6):
            rod((i*.054, .43, s*.516), (i*.054, .377, s*.516), .012, CREAM, KNIT, n=6)


def snowflake_rug():
    # The knitted motif is shaded in local metres to stay crisp across the
    # diagonals, while individual tassels and the piping have real depth.
    box((0, .016, 0), (3.084, .029, 2.139), WHITE, RUG, .013)
    for s in (-1, 1):
        for i in range(-19, 20):
            z = i*.053
            path([(1.523*s, .018, z), (1.568*s, .017, z), (1.611*s, .014, z+.009*sin(i))],
                 [.014, .011, .014], CREAM if i % 4 else GOLD, KNIT, 6)


def stocking_hearth():
    box((0, .087, 0), (2.027, .169, .682), DARK, WOOD, .047)
    box((0, .714, -.265), (1.91, 1.154, .139), INK)
    box((0, 1.108, 0), (1.879, .217, .559), "953B32", WOOD)
    for s in (-1, 1):
        for i in range(7):
            box((s*.752, .247+.142*i, -.03), (.39, .14, .546), COOKIE if i % 2 else OAK, WOOD, .018)
        box((s*.755, .666, .264), (.304, .977, .056), WHITE, DYE, .022)
        for y in (.258, 1.048):
            box((s*.755, y, .288), (.36, .088, .063), GOLD, METAL, .021)

        rod((-.5, .223, s*.087), (.5, .223, s*.087), .094, OAK, WOOD, n=12)
        with place((s*.753, 1.142, .313), rotation=rot("Z", -.161*s)):
            box((0, -.175, 0), (.182, .334, .07), WHITE, RIBBON, .035)
            orb((-.061, -.312, 0), (.155, .091, .038), WHITE, RIBBON, exponent=.78)
            box((0, -.054, .021), (.227, .119, .079), CREAM, KNIT, .036)
            star((0, -.197, .047), .066, HONEY)
            orb((0, .021, 0), .034, GOLD, METAL)
        with place((s*.791, 1.292, 0)):
            rod((0, 0, 0), (0, .212, 0), .086, CREAM, n=16, rounding=.017)
            orb((0, .267, 0), (.042, .084, .042), HONEY, FLAME)
    box((0, 1.228, 0), (1.998, .13, .67), DARK, WOOD, .036)
    box((0, 1.161, 0), (1.961, .029, .642), GOLD, METAL)
    for i in range(-14, 15):
        x = i*.057
        y = 1.234-.126*cos(i*.19)
        for s in (-1, 1):
            orb((x, y+s*.019, .32), (.071, .035, .031), FIR if (s+i) % 3 else PINE, n=7, m=4,
                rotate=rot("Z", s*.559))
        if i % 3 == 0:
            orb((x, y+.01, .355), .024, RED, n=8, m=4)
    for i in range(-3, 4):
        h = .499 + .159*cos(i*2.47)
        # Pinched and rolled flame tips, lifted separately in the game shader.
        for offset, radius, height, color in [(0, .139, h, "FF5A1F"), (.103, .082, h*.62, "FFCC36")]:
            rings([[(i*.114+r*radius*cos(a)+.067*sin(y*5+i)*y, .223+y*height, offset+r*radius*sin(a))
                    for a in (T*j/8 for j in range(8))]
                   for y,r in [(0,.5),(.22,1.),(.38,.89),(.59,.529),(.891,.163),(1.,.016)]], color, FLAME)
    for i in range(-4, 5):
        rod((.118*i, .16, .241), (.118*i, .422, .241), .022, INK, METAL, n=7)
    rod((-.54, .384, .241), (.54, .384, .241), .024, INK, METAL)
    lights([(i*.087, 1.218-.127*cos(i*.29), .323) for i in range(-10, 11)], .033, 2)
    bow((0, 1.266, .33), .295)


def holiday_gifts():
    gift((-.212, 0, -.111), (.631, .468, .592), WHITE, RIBBON, GOLD)
    with place((.311, 0, .091), turn=-.166):
        gift((0, 0, 0), (.381, .66, .462), WHITE, DYE, HONEY)
    with place((-.176, .493, -.105), turn=.26):
        gift((0, 0, 0), (.371, .301, .319), CREAM, KNIT, WHITE, RIBBON)
    gift((-.046, 0, .302), (.282, .222, .216), GOLD, METAL, FIR, KNIT)


def midnight_clock():
    box((0, .142, 0), (.856, .281, .494), DARK, WOOD, .057)
    box((0, .913, -.04), (.648, 1.34, .313), WHITE, DYE, .052)
    box((0, .819, .118), (.42, 1.014, .03), INK, b=.011)
    for s in (-1, 1):
        rod((s*.273, .261, .159), (s*.273, 1.398, .159), .043, OAK, WOOD)
        orb((s*.309, 1.979, 0), .078, GOLD, METAL)
    with motion_group(-6):
        rod((0, .579, .167), (0, 1.359, .167), .017, GOLD, METAL)
        orb((0, .579, .167), (.12, .12, .047), GOLD, METAL, 18, 10)
    for y in (.273, 1.361, 1.954):
        box((0, y, 0), (.791, .079, .456), OAK, WOOD)
    box((0, 1.653, -.016), (.737, .663, .372), WHITE, DYE, .054)
    with place((0, 1.684, .177)):
        rod((0, 0, -.066), (0, 0, .018), .303, CREAM, n=36)
        hoop((0, 0, .017), .297, .031, GOLD, METAL, n=32)
        for i in range(12):
            with place((0, 0, .031), rotation=rot("Z", i*T/12)):
                box((0, .238, 0), (.021, .057 if i % 3 == 0 else .035, .012), DARK)
        for mask, size in [(-7, .216), (-10, .157)]:
            with motion_group(mask):
                box((0, size*.5, .046), (.025, size, .014), INK)
        orb((0, 0, .052), .035, RED)
    for s in (-1, 1):
        piping([(s*.017,2.098,.127),(s*.241,2.144,.127),(s*.106,1.998,.127),(s*.314,1.972,.127)], .026, GOLD, METAL)
        for i in range(4):
            star((s*.253, .54+i*.181,.221), .027, HONEY, METAL, 4)
        rod((s*.082,.824,.17),(s*.082,1.331,.17),.005,HONEY,METAL,n=6)
        rod((s*.082,.807+s*.086,.17),(s*.082,1.034+s*.086,.17),.029,GOLD,METAL,rounding=.016)
    star((0, 2.063, .14), .177)
