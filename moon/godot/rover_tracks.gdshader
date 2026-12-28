shader_type spatial;
render_mode diffuse_burley, specular_disabled, fog_disabled, depth_draw_never;

uniform float elapsed;
uniform float lifetime;
uniform float radius;
varying float wear;

// The reference profile matches Terrain.elevation. Keep each shoulder above
// the ridge when the centre of a tyre block crosses a crest or hollow.
float elevation(vec3 n) {
    float h = smoothstep(.69,.85,abs(n.z)) *
        (.52+.22*sin(19.*n.x)*cos(26.*n.y)+.12*sin(41.*(n.x+n.y)));
    return h*h*1.58;
}

vec3 rotate_contact(vec4 q, vec3 v) {
    return v + 2.*cross(q.xyz,cross(q.xyz,v) + q.w*v);
}

void vertex() {
    wear = 1.0 - smoothstep(lifetime * .68, lifetime, elapsed - INSTANCE_CUSTOM.x);
    vec3 axis = INSTANCE_CUSTOM.yzw;
    float k = dot(axis,axis);
    if (wear <= 0.) {
        VERTEX = vec3(0.);
    } else if (k > 0.) {
        vec4 q = vec4(2.*axis,1.-k)/(1.+k);
        float base = radius + elevation(rotate_contact(q,vec3(0.,1.,0.)));
        vec3 ray = normalize(vec3(VERTEX.x,base,VERTEX.z));
        float level = radius + elevation(rotate_contact(q,ray)) + .016;
        VERTEX = ray*level - vec3(0.,base,0.);
    }
}

void fragment() {
    vec2 edge = smoothstep(vec2(.0), vec2(.19), min(UV, 1.0 - UV));
    float lug = 1.0 - smoothstep(.15, .24, abs(UV.y - .52 - .39 * abs(UV.x - .5)));
    float shoulders = smoothstep(.24, .46, abs(UV.x - .5));
    ALBEDO = mix(vec3(.14,.15,.21), vec3(.25,.25,.32), shoulders);
    ROUGHNESS = 1.0;
    ALPHA = wear * edge.x * edge.y * (.39 + .43 * lug);
}
