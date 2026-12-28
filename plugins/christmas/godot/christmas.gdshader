shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 dye : source_color;
uniform vec3 ribbon : source_color;
uniform float evening = 0.;
#include "res://plugins/external/christmas/motion.gdshaderinc"

float stitch(vec2 p, vec2 a, vec2 b) {
    vec2 v = b - a;
    return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0., 1.));
}

// Fold each octant onto one branch of the knitted snow crystal.
float crystal(vec2 p) {
    p = abs(p);
    p = vec2(max(p.x, p.y), min(p.x, p.y));
    if (p.y > .4142 * p.x) p = vec2(p.x + p.y, p.x - p.y) * .7071;
    float d = stitch(p, vec2(.04, 0.), vec2(.76, 0.));
    d = min(d, stitch(p, vec2(.46, 0.), vec2(.654, .185)));
    d = min(d, stitch(p, vec2(.29, 0.), vec2(.408, .118)));
    return min(d, length(p - vec2(.746, 0.)) - .026);
}

vec3 jacquard(vec2 p) {
    vec3 wool = vec3(1., .851, .58);
    vec3 gold = vec3(1., .51, .072);
    vec2 edge = vec2(1.54, 1.068) - abs(p);
    float border = min(edge.x, edge.y);
    float width = max(.002, fwidth(border) * .58);
    vec3 cloth = mix(dye, ribbon, smoothstep(.18 - width, .18 + width, border));
    float stripe = min(abs(border - .049), abs(border - .175));
    cloth = mix(cloth, gold, 1. - smoothstep(.012 - width, .012 + width, stripe));
    float repeat_axis = edge.x < edge.y ? p.y : p.x;
    float diamond = abs(mod(repeat_axis + .078, .156) - .078) + abs(border - .112);
    float motif = min(crystal(p), crystal((abs(p) - vec2(1.05, .0)) * 2.84));
    float flecks = length(abs(abs(p) - vec2(.982, .568))) - .033;
    float d = min(motif - .032, min(diamond - .053, flecks));
    return mix(cloth, wool, 1. - smoothstep(-width, width, d));
}

void fragment() {
    vec3 c = COLOR.rgb;
    float shine = 0.;
    if (tag == 1) c *= dye;
    if (tag == 2) c *= ribbon;
    if (tag == 4) shine = (.49 + evening * 1.98) * pulse;
    if (tag == 5) c *= .957 + .043 * sin(local.y * 161. + 2. * sin(local.x * 14. + local.z * 19.));
    if (tag == 7) shine = .31 + 1.88 * evening;
    if (tag == 8) shine = 1.27 * pulse;
    if (tag == 10) shine = .64;
    if (tag == 11) shine = 2.62 * pulse;
    if (tag == 13) c *= 1.045 + .055 * sin(90. * length(local.xz) + 32. * local.y);
    if (tag == 14) {
        // Grain follows the dough as the biscuit turns. Fade it at a distance.
        vec2 crumb = mat2(vec2(.8, -.6), vec2(.6, .8)) * local.xy * 411.;
        float grain = fract(52.982 * fract(dot(floor(crumb), vec2(.06711, .00584))));
        c *= 1. + (grain - .5) * .19 * (1. - smoothstep(.3, 1.2, fwidth(crumb.x)));
    }
    if (tag == 15) {
        float w = clamp(fwidth(UV.y) * .5, .003, .25);
        float twist = abs(fract(UV.y) - .5);
        float red = 1. - smoothstep(.18 - w, .18 + w, twist);
        red += smoothstep(.443 - w, .443 + w, twist);
        c *= mix(vec3(1., .92, .75), vec3(.69, .014, .04), red);
    }
    if (tag == 12) c *= jacquard(local.xz);
    if (tag == 6 || tag == 12) {
        float weave = (1. - smoothstep(.006, .02, fwidth(local.x))) * .054;
        c *= 1. - weave * (1. + sin(local.x * 327.) * sin((local.z + local.y) * 328.));
    }
    ALBEDO = c;
    EMISSION = c * shine;
    METALLIC = tag == 3 ? .32 : 0.;
    ROUGHNESS = tag == 3 || tag == 4 || tag == 15 ? .266 : (tag == 2 ? .43 : .717);
}
