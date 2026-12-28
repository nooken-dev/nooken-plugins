"""Snowbound houses, evergreen and the animals outside."""

from math import cos, sin, pi, atan2, hypot
from sculpt import drift, piping, rings
from craft import T, box, hoop, lathe, motion_group, orb, path, place, prism, rod, rot
from trim import (
    WHITE, SNOW, CREAM, DARK, OAK, COOKIE, INK, GOLD, HONEY, FIR, PINE, RED, ROSE,
    DYE, RIBBON, METAL, BULB, WOOD, WINDOW, bow, candy, lights, spruce, star, wreath,
)


def christmas_tree():
    spruce()


def window(at, angle=0, biscuit=False):
    with place(at, turn=angle):
        box((0, 0, 0), (1.16, 1.23, .127), CREAM if biscuit else DARK, b=.051)
        box((0, 0, .079), (.96, .97, .07), "FFBC56", WINDOW)
        for s in (-1, 1):
            box((.486*s, 0, .124), (.066, 1.05, .09), OAK, WOOD)
            box((0, .5*s, .12), (1.04, .077, .09), OAK, WOOD)
            if not biscuit:
                box((.716*s, 0, .03), (.24, 1.08, .085), WHITE, RIBBON)
                for y in (-.36, .36):
                    box((.716*s, y, .095), (.215, .059, .044), GOLD, METAL)
        box((0, 0, .13), (.054, .99, .078), CREAM)
        box((0, .045, .13), (.99, .054, .078), CREAM)
        box((0, -.605, .103), (1.33, .15, .294), DARK, WOOD, .04)
        box((0, -.543, .145), (1.31, .13, .283), SNOW, b=.061)
        box((0, .598, .055), (1.32, .132, .237), SNOW, b=.063)
        with place((0, .603, .111)):
            drift(1.313, .078, .045, sum(at))
        if biscuit:
            for s in (-1, 1):
                for i in range(5):
                    orb((s*.558, -.387+i*.2, .081), .039, (RED, PINE)[i % 2], n=7, m=4)
            for i in range(3):
                x = -.53+i*.351
                piping([(x,.487,.16), (x+.043,.279,.16), (x+.303,.279,.16),
                        (x+.351,.487,.16)], .029, SNOW, sides=6)
        else:
            for s in (-1, 1):
                star((s*.716, 0, .082), .093, HONEY, METAL, 4)
            box((0,-.594,.196),(1.168,.182,.246), WHITE, DYE, .031)
            for i in range(-6,7):
                x = .089*i
                orb((x, -.483+.028*sin(3*i), .266), (.138, .077, .092), FIR if i % 2 else PINE,
                    n=7, m=4, rotate=rot("Z",sin(i)*.56))
                if i % 2:
                    orb((x, -.467, .349), .039, RED, n=7, m=4)
            bow((0, -.532, .323), .209)


def door(biscuit):
    with place((0, 0, 2.117)):
        box((0, 1.056, -.055), (1.36, 2.125, .133), DARK, b=.065)
        box((0, .085, .079), (1.56, .17, .562), COOKIE if biscuit else OAK, WOOD, .051)
        for s in (-1, 1):
            box((s*.697, 1.079, .03), (.153, 2.04, .21), CREAM if biscuit else OAK, WOOD, .046)
        box((0, 2.111, .03), (1.61, .161, .22), CREAM if biscuit else OAK, WOOD, .052)
        for s in (-1, 1):
            if biscuit:
                piping([(.724*s,.224,.15), (.836*s,.46,.15), (.584*s,.721,.15), (.713*s,.926,.15),
                        (.856*s,1.149,.15), (.562*s,1.367,.15), (.701*s,1.697,.15)],
                       .029, RED, steps=14)
            else:
                for i in range(5):
                    box((s*(.801-.023*i), .72+i*.243, .137), (.098,.158,.091), DARK, WOOD, .013)
        with motion_group(-1):
            box((0, 1.115, .042), (1.148, 1.89, .148), WHITE, DYE if biscuit else RIBBON, .069)
            for i in range(-2, 3):
                box((.208*i, .631, .113), (.188, .745, .034), WHITE, DYE if biscuit else RIBBON)
            box((0,.879,.142),(.379,.111,.048),GOLD,METAL,.021)
            box((0,.893,.17),(.31,.039,.026),DARK,b=.01)
            for s in (-1,1):
                star((.39*s, .485, .143), .081, HONEY, METAL, 4)
            orb((.416, 1., .178), .082, GOLD, METAL)
            wreath((0, 1.493, .136), .794)
        for s in (-1, 1):
            with place((s*.915, 1.717, .097)):
                box((0, 0, 0), (.183, .278, .18), HONEY, BULB)
                for y in (-.144, .144):
                    box((0, y, 0), (.225, .065, .24), GOLD, METAL)


def walls(biscuit):
    box((0, 1.24, 0), (5.53, 2.46, 4.13), COOKIE if biscuit else "FFDFAC", b=.095)
    box((0, .193, 0), (5.66, .38, 4.238), DARK, WOOD, .069)
    for side in (-1, 1):
        for end in (-1, 1):
            box((side*2.686, 1.33, end*2.004), (.231, 2.43, .23),
                CREAM if biscuit else OAK, WOOD, .052)
            window((side*1.769, 1.366, end*2.063), pi if end < 0 else 0, biscuit)
            window((side*2.757, 1.364, end*.924), side*pi/2, biscuit)
        box((side*2.787, 2.3, 0), (.153, .173, 4.205), DARK, WOOD)
        box((0, 2.302, side*2.089), (5.59, .183, .185), DARK, WOOD)
        for i in range(6):
            orb((side*(1.02+i*.331), .241, 2.07), (.295, .171+.048*cos(i*3), .218), SNOW)
    if not biscuit:
        for i in range(8):
            y = .445+.241*i
            for s in (-1,1):
                box((s*2.747,y,0),(.089,.226,4.099), "D38951", WOOD, .026)
                box((0,y,s*2.044),(5.426,.226,.099), "D38951", WOOD, .029)
    for s in (-1,1):
        with place((s*1.817, .196, 2.124)):
            drift(1.971,.191,.104,s*.763)
    door(biscuit)
    # Capped brick chimney, matching the smoke emitter in the game.
    box((1.681, 3.624, -.596), (.65, 1.714, .701), "AA4333", WOOD, .054)
    for i in range(4):
        box((1.681, 3.49+i*.231, -.596), (.66, .038, .713), CREAM)
    box((1.681, 4.379, -.596), (.841, .174, .847), DARK, b=.041)
    box((1.681, 4.497, -.596), (.857, .168, .865), SNOW, b=.076)
    box((1.681, 4.572, -.596), (.49, .061, .505), DARK)


def gable(width, depth, base, rise, biscuit=False):
    half = width*.5
    edge = depth*.5
    prism([(-half, base), (0, base+rise), (half, base)], 0, depth-.32,
          COOKIE if biscuit else WHITE, WOOD if biscuit else DYE, .039)
    for s in (-1, 1):
        slope = rot("Z", -s*atan2(rise, half))
        with place((s*half*.5, base+rise*.5, 0), rotation=slope):
            span = hypot(half, rise)+.16
            box((0, 0, 0), (span, .293, depth), DARK, WOOD, .049)
            box((0, .173, 0), (span, .178, depth+.074), SNOW, b=.082)
            for k in (-1, 1):
                box((0, -.011, k*edge), (span, .215, .102), CREAM if biscuit else OAK, WOOD, .024)
                with place((0,.166,k*edge),turn=pi if k<0 else 0):
                    drift(span, .139, .0, s+.41*k)
                if biscuit:
                    for i in range(11):
                        orb(((i-5)*span/11, .062, k*(edge+.103)), (.069, .076, .054),
                            (RED, PINE, GOLD)[i % 3],n=8,m=5)
            with place((s*span*.49,.148,0),turn=s*pi/2):
                drift(depth+.09, .147, .029, s)
            if biscuit:
                for i in range(8):
                    z=(i-3.5)*depth/8
                    orb((s*span*.399,.259,z),(.166,.118,.169),(PINE,RED,GOLD)[i%3])
                for i in range(3):
                    x=s*(i*.197-.202)*span
                    path([(x+.093*sin(j*T/8),.261,(j/48-.5)*depth) for j in range(49)], .032, "FFD7BB", n=6)
            else:
                # Shallow ridges of packed snow over each row of roof tiles.
                for i in range(3):
                    with place((s*(i*.225-.183)*span,.236,0),turn=s*pi/2):
                        drift(depth-.057, .057, 0, i+.6*s)
    box((0, base+rise+.137, 0), (.32, .266, depth+.112), SNOW, b=.126)
    lights([(i*half/14, base+rise*(1-abs(i)/14)-.176, edge+.106) for i in range(-14, 15)], .058)


def gingerbread_house():
    walls(True)
    gable(6.093, 4.749, 2.387, 1.684, True)
    # Peppermint pinwheel set into the gable, with a piped icing surround.
    at = (0, 3.032, 2.271)
    with place(at):
        rod((0, 0, -.127), (0, 0, .035), .423, CREAM, n=32)
        for i in range(8):
            with place((0, 0, .044), rotation=rot("Z", i*pi/4)):
                prism([(0, 0), (.174, .062), (.381, .01), (.359, .149), (.19, .153)],
                      0, .031, WHITE, RIBBON, .007)
        hoop((0, 0, .027), .413, .041, GOLD, METAL, n=32)
    for s in (-1, 1):
        with place((s*2.656, .05, 2.237), turn=pi if s > 0 else 0):
            candy((0, 0, 0), 2.33)
        for i in range(6):
            orb((s*(.42+i*.419), 2.335, 2.18), .105, (RED, PINE, GOLD)[i % 3])
        # Royal icing scrolls and sugar pearls around the peppermint.
        with place((0,0,2.228)):
            piping([(.393*s,2.714,0), (.811*s,3.179,0), (1.17*s,2.698,0), (.874*s,2.661,0),
                    (.776*s,2.638,0), (.734*s,2.798,0), (.889*s,2.804,0)],.032,SNOW,steps=12)
            star((s*1.296,2.673,.01),.139,CREAM,0,4)
            for i in range(6):
                orb((s*(.405+i*.269),2.502,0),.044,SNOW,n=7,m=4)
    for i in range(-5, 6):
        orb((0, 4.348, i*.41), .164, (ROSE, HONEY, PINE)[i % 3])


def winter_chalet():
    walls(False)
    # Main ridge runs across the house. A second steep gable projects over
    # the porch, with half timbering and a gilded compass rose.
    with place((0, 0, 0), turn=pi/2):
        gable(4.781, 6.054, 2.408, 1.613)
    with place((0, 0, 1.426)):
        gable(2.652, 2.286, 2.399, 1.514)
    with place((0, 3.053, 2.444)):
        hoop((0, 0, 0), .347, .052, OAK, WOOD)
        rod((0, 0, -.08), (0, 0, .006), .325, HONEY, WINDOW, n=24)
        star((0, 0, .045), .289, GOLD, METAL, 8, .38)
    for s in (-1, 1):
        for i in range(3):
            x = s*(1.54+i*.519)
            box((x, 2.315, 2.206), (.121, .245, .35), DARK, WOOD, .021)
        lights([(s*(1.24+.182*i), 2.368-.203*sin(pi*i/10), 2.465) for i in range(11)], .058)
        for z in (-1.89, 0, 1.89):
            box((s*2.75, 2.563, z), (.208, .406, .17), OAK, WOOD)
        box((s*2.744, 3.181, 0), (.245, .157, 2.202), OAK, WOOD)
        for k in (-1,1):
            rod((s*2.76,2.383,k*1.06),(s*2.76,3.292,k*.16),.081,OAK,WOOD,n=8)
        # Cutout star, paired ridge struts and a turned porch baluster.
        star((s*.369, 2.606, 2.449), .118, HONEY, METAL, 4)
        rod((s*.742,2.394,2.452),(s*.055,3.487,2.452),.042,OAK,WOOD)
        lathe((s*.78,.116,2.359), [(0,.134),(.31,.114),(.39,.128),(.48,.079),
              (1.61,.079),(1.71,.108),(1.828,.081),(2.171,.122),(2.317,.151)], OAK, WOOD, n=10)
        for h in (.507,1.814,2.174):
            hoop((s*.78,h,2.359), .101,.023,GOLD,METAL,plane="y")
        piping([(.779*s,1.796,2.36),(.881*s,2.114,2.36),(1.073*s,2.186,2.36),
                (1.247*s,2.305,2.36)],.063,DARK,WOOD)
        bow((s*.779, 1.884, 2.474), .359)
    for i in range(-4, 5):
        x=i*.231
        box((x,2.438,2.537),(.121,.229,.102),WHITE,RIBBON,.024)
    box((0,2.574,2.544),(2.171,.069,.164),OAK,WOOD)
    with place((0,2.641,2.542)):
        drift(2.21,.063,0)


def reindeer():
    fur = "AB5D34"
    orb((0, .728, -.094), (.316, .343, .529), fur, n=18, m=10, shade=.21)
    orb((0, .823, .222), (.285, .425, .245), CREAM, n=14, m=8, rotate=rot("X", .23))
    for s in (-1, 1):
        for f in (-1, 1):
            offset = .056*s*f
            leg = (.178*s, .12, .359*f-.076+offset)
            # A tapered hock and raised knee give the four legs different lines.
            rings([[(s*.17+r*cos(a), y, .331*f-.078+offset*.7+shift+r*sin(a))
                    for a in (T*j/9 for j in range(9))]
                   for y,r,shift in [(.105,.061,.021*f),(.216,.079,.017*f),
                                     (.363,.055,.039*f),(.449,.089,.053*f),
                                     (.55,.121,-.049*f),(.744,.125,-.057*f)]],fur,level=2)
            hoop((leg[0], .168, leg[2]),.077,.014,CREAM,plane="y")
            orb(leg, (.091, .123, .103), DARK, exponent=.73)
        for z, y in ((-.225, .839), (-.351, .876), (-.126, .905), (-.041, .825)):
            orb((s*.243, y, z), (.049, .038, .05), CREAM, n=8, m=5)
    with motion_group(-3):
        orb((0, .906, -.611), (.121, .098, .161), CREAM, rotate=rot("X", .69))
    rod((0, .856, .219), (0, 1.272, .372), .238, fur, top=.183, n=16, rounding=.063)
    rod((0, .962, .27), (0, 1.087, .31), .255, WHITE, RIBBON, top=.247, n=20, rounding=.025)
    for i in range(17):
        with place((0,1.026,.288),turn=T*i/17):
            box((0,-.006,.254),(.041,.041,.012),CREAM,b=.003,rotate=rot("Z",pi/4))
    orb((0, .947, .531), .087, GOLD, METAL, n=14, m=8)
    orb((0, .926, .613), .018, DARK)
    path([(0,.937,.615),(0,.907,.608),(0,.882,.581)],.006,DARK)
    for i in range(-2,3):
        orb((i*.041,.869-.046*cos(.89*i),.447),(.045,.067,.022),CREAM,
            rotate=rot("Z",i*.268))
    hoop((0, .942, .532), .086, .011, HONEY, METAL, plane="y")
    with motion_group(-2):
        orb((0, 1.329, .404), (.319, .296, .306), "C47740", n=20, m=12)
        orb((0, 1.246, .608), (.213, .135, .163), CREAM, n=16, m=9)
        for i in range(-1,2):
            orb((i*.049,1.571,.514), (.039,.038,.087), "A6502C",
                rotate=rot("Y",i*.41) @ rot("X",.37))
        orb((0, 1.309, .747), (.093, .074, .065), RED, BULB, 14, 8)
        orb((-.024, 1.338, .797), .017, WHITE)
        path([(-.069, 1.22, .755), (0, 1.192, .76), (.069, 1.22, .755)], .009, DARK)
        for s in (-1, 1):
            piping([(s*.139,1.48,.592), (s*.161,1.503,.585),
                    (s*.199,1.491,.563), (s*.209,1.477,.566)],.011,DARK)
            orb((s*.177, 1.395, .639), (.043, .056, .041), INK)
            orb((s*.177-.011, 1.415, .674), .014, WHITE)
            orb((s*.237, 1.313, .598), (.047, .024, .022), ROSE, rotate=rot("Y", .75*s))
            with place((s*.337, 1.483, .367), rotation=rot("Z", -s*1.15)):
                orb((0, 0, 0), (.088, .185, .062), fur)
                orb((0, .018, .04), (.052, .128, .031), "F6AB81")
            path([(s*.155, 1.49, .324), (s*.207, 1.728, .307), (s*.331, 1.841, .29),
                  (s*.337, 1.997, .25)], [.054, .048, .042, .031], DARK)
            for x, y, z, ex, ey, ez in [(.208, 1.728, .307, .128, 1.858, .346),
                                       (.331, 1.841, .29, .447, 1.905, .278)]:
                rod((s*x, y, z), (s*ex, ey, ez), .034, DARK, top=.031)
                orb((s*ex, ey, ez), .031, DARK)
            orb((s*.337, 1.997, .25), .031, DARK)
            orb((s*.13, 1.808, .351), .045, GOLD, METAL)
        bow((-.241, 1.563, .479), .191)
        for i in range(2):
            orb((-.197-i*.053,1.596,.497), .024, RED)


def snowman():
    orb((0, .449, 0), (.478, .506, .474), SNOW, n=22, m=13, shade=.12)
    for y, z in ((.364, .467), (.561, .46), (.731, .389)):
        orb((0, y, z), .051, INK)
    for s in (-1, 1):
        h = .954+.133*s
        rod((s*.308, .622, 0), (s*.598, h, 0), .033, DARK, WOOD)
        orb((s*.6, h, 0), (.084, .126, .094), WHITE, RIBBON, rotate=rot("Z", -s*.52))
        orb((s*.515, h+.021, .021), .054, WHITE, RIBBON)
        rod((s*.51, h-.134, 0), (s*.554, h-.078, 0), .087, CREAM)
    orb((0, .88, 0), (.38, .128, .366), WHITE, DYE)
    box((.174, .679, .403), (.148, .477, .074), WHITE, DYE, .035, rot("Z", .32))
    for i in range(3):
        box((.231-i*.017, .506+.045*i, .441), (.154, .019, .019), HONEY, b=.008, rotate=rot("Z", .32))
    for i in range(20):
        with place((0,.882,0),turn=i*T/20):
            box((0,0,.367),(.044,.044,.012),CREAM,b=.006,rotate=rot("Z",pi/4))
    for i in range(6):
        path([(.147+i*.027,.477,.423),(.184+i*.026,.346,.432)],.009,WHITE,DYE,n=6)
    with motion_group(-9):
        orb((0, 1.185, 0), .363, SNOW, n=22, m=13)
        for s in (-1, 1):
            orb((s*.139, 1.259, .328), .039, INK)
            orb((s*.197, 1.175, .293), (.057, .031, .025), ROSE, rotate=rot("Y", s*.5))
        rod((0, 1.193, .336), (.022, 1.219, .547), .063, "FF7526", top=.008)
        for i in range(-2, 3):
            orb((i*.057, 1.076+i*i*.01, .348-i*i*.003), .018, INK)
        with place((-.029, 1.451, 0), rotation=rot("Z", .145)):
            lathe((0, 0, 0), [(0, .389), (.045, .392), (.051, .249), (.311, .278), (.359, .265)], INK, n=24)
            rod((0, .071, 0), (0, .155, 0), .265, WHITE, RIBBON, n=24)
            star((.103, .138, .259), .089)
            for i in range(3):
                orb((-.143-.043*i,.145,.216-i*.034),(.062,.109,.032),PINE,
                    rotate=rot("Z",.319+i*.338))
                orb((-.118-i*.021,.109+.036*cos(i*4.),.251),.032,RED)


def winter_lantern():
    lathe((0, 0, 0), [(0, .226), (.108, .224), (.146, .151), (.41, .136), (.52, .081),
                       (1.77, .072), (1.89, .148)], WHITE, DYE)
    for y, r in ((.126, .186), (.486, .118), (1.806, .115)):
        hoop((0, y, 0), r, .027, GOLD, METAL, plane="y")
    for i in range(18):
        with place((0,1.521,0), turn=i*T/18):
            orb((0,.012*sin(i),.135),(.065,.072,.093), FIR if i % 2 else PINE, n=8, m=5)
            if i%3==0:orb((.016, .013, .216),.031,RED)
    bow((0, 1.559, .176), .44)
    for s in (-1,1):
        for k in (-1,1):
            rod((.149*s,1.906,.149*k),(-.149*s,2.199,.149*k),.011,DARK,METAL)
            rod((.149*s,1.906,.149*k),(.149*s,2.199,-.149*k),.011,DARK,METAL)
    box((0, 2.043, 0), (.309, .413, .309), HONEY, WINDOW, .046)
    for s in (-1, 1):
        for k in (-1, 1):
            rod((.134*s, 1.858, .134*k), (.186*s, 2.26, .186*k), .027, DARK, METAL)
    box((0, 1.849, 0), (.398, .067, .398), DARK, METAL)
    with place((0, 2.251, 0), turn=pi/4):
        lathe((0, 0, 0), [(-.032, .357), (.02, .37), (.145, .065)], WHITE, DYE, n=4, smooth=False)
        lathe((0, 0, 0), [(.033, .351), (.079, .302), (.166, .06)], SNOW, n=4)
    orb((0, 2.426, 0), .056, GOLD, METAL)


def holly_wreath():
    wreath((0, .61, .019), 1.04)


def light_garland():
    for s in (-1, 1):
        points = [(s*(.43+.415*cos(i*pi/18)), .427-.229*sin(i*pi/18), 0) for i in range(19)]
        path(points, .054, FIR)
        lights([(x, y-.033, .071) for x, y, z in points], .043, 2)
        for i, (x, y, z) in enumerate(points):
            orb((x, y+.034, -.019), (.069, .048, .056), PINE if i % 2 else FIR, n=7, m=4)
        bow((s*.826, .43, .093), .191)
    bow((0, .409, .081), .32)
