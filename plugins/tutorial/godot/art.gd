extends RefCounted
## The offline preview reads these same vector layers. Keep the motion separate
## so a real press, drag or pointer hover can take over the demonstration.
const U := preload("res://ui/paint.gd")
const Glove := preload("res://ui/glove_cursor.gd")
const KEYCAP := """
<svg xmlns="http://www.w3.org/2000/svg" width="100" height="88" viewBox="0 0 100 88">
<defs>
<linearGradient id="face" x1=".25" y1="0" x2=".5" y2="1"><stop stop-color="{highlight}"/><stop offset=".23" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>
<linearGradient id="wall" x2="1" y2=".16"><stop stop-color="{top}"/><stop offset=".18" stop-color="{edge}"/><stop offset=".77" stop-color="{edge}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>
</defs>
<g stroke-linejoin="round" stroke-linecap="round">
<path fill="url(#wall)" stroke="{mouse_detail}" stroke-width="4" d="M9 17Q11 4 25 4H75Q89 4 91 17L97 62Q100 81 82 83Q50 87 18 83Q0 81 3 62Z"/>
<path d="M5 66L14 51Q49 59 86 51L95 66Q95 78 81 80Q50 83 19 80Q5 78 5 66" fill="{edge}"/>
<path d="M11 69L17 57Q45 66 83 57L89 69Q53 76 11 69Z" fill="{highlight}" opacity=".24"/>
<path fill="url(#face)" stroke="{mouse_detail}" stroke-width="3" d="M9 19Q10 3 25 3Q50 1 75 3Q90 3 91 19L93 47Q94 61 79 63Q50 66 21 63Q6 61 7 47Z"/>
<path fill="none" stroke="{highlight}" stroke-width="4" stroke-opacity=".84" d="M14 28Q13 11 25 10L62 9"/>
<path fill="none" stroke="{edge}" stroke-width="3" d="M19 55Q50 60 81 55"/>
<path fill="none" stroke="{mouse_detail}" stroke-width="2.3" stroke-opacity=".37" d="M14 62L11 72M86 62L89 72"/>
</g></svg>
"""
const SOCKET := """
<svg xmlns="http://www.w3.org/2000/svg" width="104" height="40">
<rect width="104" height="40" rx="16" fill="{arrow_outline}"/>
<path d="M9 26Q10 35 27 35H77Q94 35 95 26" stroke="{inlay}" stroke-width="2" opacity=".48" fill="none"/>
</svg>
"""
const MOUSE := """
<svg xmlns="http://www.w3.org/2000/svg" width="80" height="100" viewBox="0 0 80 100">
<defs>
<linearGradient id="porcelain" x2=".3" y2="1"><stop stop-color="{highlight}"/><stop offset=".6" stop-color="{mouse_background}"/><stop offset="1" stop-color="{mouse_shade}"/></linearGradient>
<linearGradient id="lit" x2=".3" y2="1"><stop stop-color="{pointer}"/><stop offset=".6" stop-color="{enamel}"/><stop offset="1" stop-color="{enamel_edge}"/></linearGradient>
</defs>
<g stroke-linejoin="round" stroke-linecap="round">
<path fill="{mouse_detail}" d="M3 50C3 15 16 2 40 2S77 15 77 50V59C77 84 64 98 40 98S3 84 3 59Z"/>
<path fill="url(#porcelain)" d="M7 48C7 18 18 6 40 6S73 18 73 48V56C73 79 61 91 40 91S7 79 7 56Z"/>
<path fill="url(#{left})" stroke="{mouse_detail}" stroke-width="2.6" d="M6 44Q6 4 40 4V41Q20 41 6 44Z"/>
<path fill="url(#{right})" stroke="{mouse_detail}" stroke-width="2.6" d="M74 44Q74 4 40 4V41Q60 41 74 44Z"/>
<path d="M10 33Q13 11 34 8M46 8Q64 10 68 26M11 49Q40 44 69 49" fill="none" stroke="{highlight}" stroke-opacity=".7" stroke-width="3"/>
<rect x="33" y="12" width="14" height="25" rx="6" fill="{mouse_detail}"/>
<rect x="35.5" y="14" width="9" height="20" rx="4" fill="{wheel}"/>
<path stroke="{highlight}" stroke-opacity=".65" stroke-width="1.6" d="M38 18H42M38 22H42M38 26H42"/>
</g></svg>
"""
const PIN := """
<svg xmlns="http://www.w3.org/2000/svg" width="100" height="160" viewBox="0 0 100 160">
<defs>
<linearGradient id="sun" x2=".2" y2="1"><stop stop-color="{pointer}"/><stop offset=".45" stop-color="{enamel}"/><stop offset="1" stop-color="{enamel_edge}"/></linearGradient>
<linearGradient id="bay" x2=".1" y2="1"><stop stop-color="{inlay}"/><stop offset="1" stop-color="{hint_background}"/></linearGradient>
</defs>
<g stroke-linecap="round">
<path d="M50 16L51 5M25 24L18 15M75 24L83 15" fill="none" stroke="{enamel_edge}" stroke-width="11"/>
<path d="M50 15L51 5M25 23L18 14M75 23L83 14" fill="none" stroke="{mouse_background}" stroke-width="8"/>
<path fill="url(#sun)" stroke="{enamel_edge}" stroke-width="2" d="M50 32A46 46 0 0 1 87 106L57 147Q50 157 43 147L13 106A46 46 0 0 1 50 32Z"/>
<path d="M11 70Q18 34 55 36" fill="none" stroke="{highlight}" stroke-width="4" stroke-opacity=".75"/>
<circle cx="50" cy="79" r="35" fill="{pointer}"/>
<circle cx="50" cy="77" r="34" fill="url(#bay)" stroke="{inlay_edge}" stroke-width="2"/>
<g fill="{mouse_background}" stroke="{inlay_edge}" stroke-width=".9">
<path transform="rotate(-10 38 82)" d="M30 87C28 76 27 65 36 65Q49 65 44 87ZM31 89H44C46 101 31 103 31 89Z"/>
<path transform="rotate(12 61 74)" d="M54 79C49 57 57 55 62 55Q73 56 68 79ZM54 81H68C68 94 52 94 54 81Z"/>
</g></g></svg>
"""
# Each direction has its own face. Keep the shine on the upper edge and
# the amber bevel three units below it, even on a downward-pointing cue.
const ARROW_RIGHT := """
<svg xmlns="http://www.w3.org/2000/svg" width="48" height="44" viewBox="0 0 48 44">
<path fill="{arrow_outline}" d="M8 10H21V7Q21 -3 30 2L45 16Q51 22 45 28L30 42Q21 47 21 36V33H8Q1 33 1 26V17Q1 10 8 10Z"/>
<path fill="{enamel_edge}" d="M8 13H24V7Q24 2 29 5L43 18Q47 22 43 26L29 38Q24 42 24 36V29H8Q4 29 4 25V17Q4 13 8 13Z"/>
<path fill="{pointer}" d="M8 13H24V7Q24 2 29 5L43 18Q46 21 43 23L29 35Q24 39 24 33V26H8Q4 26 4 22V17Q4 13 8 13Z"/>
<path d="M7 18Q7 15 10 15H26V8Q26 6 28 7L35 14" fill="none" stroke="{highlight}" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round" opacity=".7"/></svg>
"""
const ARROW_LEFT := """
<svg xmlns="http://www.w3.org/2000/svg" width="48" height="44" viewBox="0 0 48 44">
<path fill="{arrow_outline}" d="M40 10H27V7Q27 -3 18 2L3 16Q-3 22 3 28L18 42Q27 47 27 36V33H40Q47 33 47 26V17Q47 10 40 10Z"/>
<path fill="{enamel_edge}" d="M40 13H24V7Q24 2 19 5L5 18Q1 22 5 26L19 38Q24 42 24 36V29H40Q44 29 44 25V17Q44 13 40 13Z"/>
<path fill="{pointer}" d="M40 13H24V7Q24 2 19 5L5 18Q2 21 5 23L19 35Q24 39 24 33V26H40Q44 26 44 22V17Q44 13 40 13Z"/>
<path d="M6 20L20 7Q22 6 22 8V15H38" fill="none" stroke="{highlight}" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round" opacity=".7"/></svg>
"""
const ARROW_UP := """
<svg xmlns="http://www.w3.org/2000/svg" width="44" height="48" viewBox="0 0 44 48">
<path fill="{arrow_outline}" d="M10 40V28H7Q-4 28 2 18L16 3Q22 -3 28 3L42 18Q48 28 37 28H34V40Q34 47 27 47H17Q10 47 10 40Z"/>
<path fill="{enamel_edge}" d="M13 40V25H7Q2 25 5 20L18 6Q22 2 26 6L39 20Q42 25 37 25H31V40Q31 44 27 44H17Q13 44 13 40Z"/>
<path fill="{pointer}" d="M13 37V22H7Q3 22 6 18L19 5Q22 2 25 5L38 18Q41 22 37 22H31V37Q31 41 27 41H17Q13 41 13 37Z"/>
<path d="M9 18L20 7Q22 5 24 7L29 12M16 25V35" fill="none" stroke="{highlight}" stroke-width="2.4" stroke-linecap="round" opacity=".7"/></svg>
"""
const ARROW_DOWN := """
<svg xmlns="http://www.w3.org/2000/svg" width="44" height="48" viewBox="0 0 44 48">
<path fill="{arrow_outline}" d="M10 8Q10 1 17 1H27Q34 1 34 8V18H37Q48 18 42 28L28 44Q22 51 16 44L2 28Q-4 18 7 18H10Z"/>
<path fill="{enamel_edge}" d="M13 8Q13 4 17 4H27Q31 4 31 8V21H37Q42 21 39 26L26 41Q22 46 18 41L5 26Q2 21 7 21H13Z"/>
<path fill="{pointer}" d="M13 8Q13 4 17 4H27Q31 4 31 8V21H37Q41 21 38 24L25 38Q22 42 19 38L6 24Q3 21 7 21H13Z"/>
<path d="M16 18V10Q16 7 19 7H26M9 23H14" fill="none" stroke="{highlight}" stroke-width="2.4" stroke-linecap="round" opacity=".7"/></svg>
"""
const PRINT := """
<svg xmlns="http://www.w3.org/2000/svg" width="14" height="26">
<path fill="{enamel_edge}" d="M2 17C-2 10 0 2 7 2S15 10 12 17ZM2 19H12C13 28 1 28 2 19Z"/>
<path fill="{mouse_background}" d="M2 15C-2 8 0 0 7 0S15 8 12 15ZM2 17H12C13 26 1 26 2 17Z"/></svg>
"""

var mouse := {}
var caps := []
var socket: Texture2D
var hand: Texture2D
var pin: Texture2D
var arrow_left: Texture2D
var arrow_right: Texture2D
var arrow_up: Texture2D
var arrow_down: Texture2D
var boot: Texture2D


func refresh() -> void:
    var colors := {}
    for role in ["mouse_background","mouse_detail","mouse_shade","highlight","pointer",
            "arrow_outline","enamel","enamel_edge","inlay","inlay_edge","hint_background"]:
        colors[role] = U.svg_color(StringName("tutorial."+role))
    pin = _render(PIN,colors)
    arrow_left = _render(ARROW_LEFT,colors)
    arrow_right = _render(ARROW_RIGHT,colors)
    arrow_up = _render(ARROW_UP,colors)
    arrow_down = _render(ARROW_DOWN,colors)
    boot = _render(PRINT,colors)
    socket = _render(SOCKET,colors)
    caps.clear()
    for lit in [false,true]:
        colors.top = colors.pointer if lit else colors.highlight
        colors.bottom = colors.enamel if lit else colors.mouse_background
        colors.edge = colors.enamel_edge if lit else colors.mouse_shade
        caps.append(_render(KEYCAP,colors))
    var glove := {}
    for role in ["cloth","fold_shadow","finger_highlight","stitch","cuff","cuff_highlight","cuff_button","outline"]:
        glove[role] = U.svg_color(StringName("glove_cursor."+role))
    hand = _render('<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40"><g stroke="{outline}" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round">' + Glove.HAND + Glove.CUFF + '</g></svg>',glove)
    for name in ["walk","orbit","zoom"]:
        colors.left = "lit" if name == "walk" else "porcelain"
        colors.right = "lit" if name == "orbit" else "porcelain"
        colors.wheel = colors.enamel if name == "zoom" else colors.inlay
        mouse[name] = _render(MOUSE,colors)


func _render(art: String, colors: Dictionary) -> Texture2D:
    var image := Image.new()
    image.load_svg_from_string(art.format(colors),3.)
    return ImageTexture.create_from_image(image)


# A key travels into a stationary socket. The glove follows the top face,
# and real keyboard input takes precedence over the idle demonstration.
func keycap(canvas: Control, label: String, at: Vector2, width: float, height: float,
        lit: bool, press: float) -> void:
    var unit := height/100.
    var travel := 13.*unit*press
    var face := Rect2(at+Vector2(0,travel),Vector2(width,height*.88-travel*.58))
    canvas.draw_texture_rect(socket,Rect2(at+Vector2(-2,57)*unit,Vector2(width+4.*unit,40.*unit)),false)
    canvas.draw_texture_rect(caps[int(lit)],face,false)
    var font := U.font(U.HEAVY)
    var px := U.px(U.DISPLAY)
    var space := width*.75
    var measured := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
    var fitted := mini(px,floori(px*space/maxf(measured,1.)))
    var center := face.position.y+face.size.y*.375
    var baseline := center+(font.get_ascent(fitted)-font.get_descent(fitted))*.5
    canvas.draw_string(font,Vector2(at.x,baseline),label,HORIZONTAL_ALIGNMENT_CENTER,width,fitted,U.color(&"tutorial.mouse_detail"))


func keyboard(canvas: Control, labels: Array, active: int, held: int, phase: float) -> void:
    var ratio := minf(canvas.size.x/320.,canvas.size.y/144.)
    var offset := (canvas.size - Vector2(320,144)*ratio)*.5
    var tick := fmod(phase,2.2)
    var dip := 0. if U.reduced_motion else smoothstep(.35,.58,tick)*(1.-smoothstep(1.32,1.58,tick))
    if held >= 0: dip = 1. if held == active else 0.
    for i in 2:
        if not labels[i]: continue
        var x := 104.+112.*i if labels[1-i] else 160.
        var lit := i == active
        var press := dip if lit else (1. if i == held else 0.)
        keycap(canvas,labels[i],offset+Vector2(x-48.,44.)*ratio,96.*ratio,98.*ratio,lit,press)
        if lit:
            var side := -1. if i == 0 else 1.
            canvas.draw_set_transform(offset+Vector2(x+side*(78.+5.*dip),82.)*ratio,0.,Vector2.ONE*ratio)
            canvas.draw_texture_rect(arrow_left if i == 0 else arrow_right,Rect2(-21,-19,42,38),false)
            canvas.draw_set_transform(offset+Vector2(x+14.,45.+17.*dip)*ratio,PI+.21,Vector2.ONE*ratio)
            canvas.draw_texture_rect(hand,Rect2(-18,-3,56,56),false)
            canvas.draw_set_transform(Vector2.ZERO)
            if dip>.6:
                for line in [-1,1]:
                    var a := offset + Vector2(x+14.+line*19.,42.)*ratio
                    canvas.draw_line(a,a+Vector2(line*9.,-9.)*ratio,U.color(&"tutorial.pointer"),3.*ratio,true)


func gesture(canvas: Control, kind: String, phase: float, drag: float) -> void:
    var center := canvas.size*.5
    var wave := 0. if U.reduced_motion else sin(phase*3.)
    var offset := 0.
    var angle := 0.
    var cream := U.color(&"tutorial.key_hint")
    var ink := U.color(&"tutorial.mouse_detail")
    var gold := U.color(&"tutorial.pointer")
    if kind == "orbit":
        offset = 56. * (drag if is_finite(drag) else wave)
        for i in range(-7,8):
            canvas.draw_circle(center+Vector2(i*14.,0),3.4,cream,true,-1.,true)
        for side in [-1,1]:
            canvas.draw_set_transform(center + Vector2(side*(center.x-25.+wave*2.),0))
            canvas.draw_texture_rect(arrow_left if side < 0 else arrow_right,Rect2(-22,-20,44,40),false)
            if not U.reduced_motion:
                for i in [1,2]:
                    var tail := Vector2(offset+side*i*15.,0)
                    canvas.draw_set_transform(center+tail,0.)
                    canvas.draw_texture_rect(mouse[kind],Rect2(-32,-40,64,80),false,Color(1,1,1,.24/i))
        angle = offset*.002
    elif kind == "zoom":
        for side in [-1,1]:
            canvas.draw_set_transform(center+Vector2(side*74.,side*(8.+wave*5.)))
            canvas.draw_texture_rect(arrow_up if side < 0 else arrow_down,Rect2(-18,-20,36,40),false)
    elif kind == "walk":
        offset = -62.
        for i in 4:
            canvas.draw_set_transform(center+Vector2(-10+18*i,6 if i%2 else -2),PI*.5)
            canvas.draw_texture_rect(boot,Rect2(-5,-8,10,16),false)
        canvas.draw_set_transform(center+Vector2(87,-wave*3.),0.)
        canvas.draw_texture_rect(pin,Rect2(-25,-40,50,80),false)
    var pos := center+Vector2(offset,0)
    var press := 1.-.065*maxf(0.,wave) if kind == "walk" else 1.
    canvas.draw_set_transform(pos,angle,Vector2.ONE*press)
    canvas.draw_texture_rect(mouse[kind],Rect2(-34,-38,68,85),false,Color(ink,.36))
    canvas.draw_texture_rect(mouse[kind],Rect2(-34,-43,68,85),false)
    if kind == "zoom":
        canvas.draw_circle(Vector2(0,-22+wave*6.),3.5,gold,true,-1.,true)
    else:
        var at := Vector2(-16 if kind=="walk" else 16,-22)
        var strength := 1. if is_finite(drag) or U.reduced_motion else (wave+1.)*.5
        canvas.draw_arc(at,6.+5.*strength,0,TAU,24,Color(cream,1.-strength*.65),2.,true)
        canvas.draw_circle(at,3.5,cream,true,-1.,true)
    canvas.draw_set_transform(Vector2.ZERO)


func marker(canvas: Control, origin: Vector2, point: Vector2, pulse: float, hovered: bool, walking: bool) -> void:
    var line := point-origin
    var length := line.length()
    var along := line.normalized()
    var count := maxi(0,floori((length-80.)/25.))
    for i in count:
        var offset := along.orthogonal()*(-5. if i%2 else 5.)
        var step := origin+along*(36.+25.*i)+offset
        canvas.draw_set_transform(step,along.angle()+PI*.5)
        canvas.draw_texture_rect(boot,Rect2(-6,-10,12,20),false)
    var cream := U.color(&"tutorial.ground_outline")
    var wash := U.color(&"tutorial.ground_fill")
    var scale := 1.13 if hovered else 1.
    canvas.draw_set_transform(point,0.,Vector2(1.,.48)*scale)
    canvas.draw_circle(Vector2.ZERO,53.,wash,true,-1.,true)
    for radius in [43.,56.+pulse*8.]:
        canvas.draw_arc(Vector2.ZERO,radius,0,TAU,64,wash,15.,true)
        canvas.draw_arc(Vector2.ZERO,radius,0,TAU,64,cream,4.,true)
    canvas.draw_circle(Vector2.ZERO,21.-pulse*4.,Color(U.color(&"tutorial.mouse_detail"),.24),true,-1.,true)
    if not walking or length > 95.:
        canvas.draw_set_transform(point-Vector2(0.,pulse*6.),0.,Vector2.ONE*scale)
        canvas.draw_texture_rect(pin,Rect2(-37,-118,74,118),false)
    canvas.draw_set_transform(Vector2.ZERO)
