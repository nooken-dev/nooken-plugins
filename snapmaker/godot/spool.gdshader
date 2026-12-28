shader_type canvas_item;
render_mode unshaded;

uniform vec4 filament[4] : source_color;
uniform int bands = 1;
uniform vec4 flange : source_color;
uniform vec4 hub : source_color;
uniform vec4 rim : source_color;
uniform vec4 accent : source_color;
uniform bool empty = false;
uniform float angle = 0.;
const float tilt = .44;
const float depth = .37;

// Distances are in reel radii. Keep even the narrowest rim smooth at HUD size.
float inside(float distance_to_edge) {
    return clamp(.5 - distance_to_edge / max(fwidth(distance_to_edge), .0001), 0., 1.);
}

vec2 disk(vec2 p) {
    float x = p.x / tilt;
    return vec2(x, p.y - .25 * x);
}

vec3 winding(float fraction) {
    return filament[clamp(int(fraction * float(bands)), 0, bands - 1)].rgb;
}

void fragment() {
    vec2 p = UV * vec2(1.6, 2.4) - vec2(.6, 1.2);
    p.y += p.x * .13;
    float back = length(disk(p - vec2(depth, 0.)));
    vec3 color = mix(hub.rgb, flange.rgb, inside(back - .94));
    color = mix(color, rim.rgb, .46 * inside(abs(back - .9) - .035));

    // Side of the cylinder between two offset ellipses. Lighting stays fixed
    // while the cutouts in the near flange rotate about the spindle.
    float radius = empty ? .32 : .86;
    float height = radius * sqrt(1.0625);
    float curve = sqrt(max(0., height * height - p.y * p.y));
    float along = (p.x - tilt * (.25 * p.y + curve) / 1.0625) / depth;
    float sleeve = inside(abs(p.y) - height) * inside(abs(along - .5) - .5);
    float y = p.y / height;
    vec3 thread = empty ? hub.rgb : winding(along);
    float rib = sin(along * TAU * 3.) * (1. - smoothstep(.08, .24, fwidth(along)));
    thread *= 1. - .4 * smoothstep(.05, 1., y) + .065 * rib;
    thread = mix(thread, rim.rgb, .4 * exp(-14. * (y + .53) * (y + .53)));
    color = mix(color, thread, sleeve);

    vec2 q = disk(p);
    float r = length(q);
    float a = atan(q.y, q.x + .00001) - angle;
    vec3 face = mix(flange.rgb, rim.rgb, .17 * (1. - q.y));
    face = mix(face, hub.rgb, inside(r - .84));
    float slots = max(abs(r - .59) - .24, .27 - abs(sin(1.5 * a)));
    vec3 stripe = winding(fract(a / TAU));
    face = mix(face, stripe, empty ? 0. : inside(slots));
    face = mix(face, rim.rgb, inside(abs(r - .25) - .077));
    face = mix(face, rim.rgb, inside(length(q - .63 * vec2(cos(angle), sin(angle))) - .105));
    face = mix(face, accent.rgb, inside(abs(r - .945) - .055));
    color = mix(color, face, inside(r - 1.));
    COLOR *= vec4(color, max(sleeve, max(inside(back - .97), inside(r - 1.))));
}
