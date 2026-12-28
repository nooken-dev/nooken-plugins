shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, skip_vertex_transform;
uniform float elapsed;
uniform vec3 dust_tint = vec3(1.0);
varying float opacity;
varying float powder;

void vertex() {
    float age = clamp((elapsed-INSTANCE_CUSTOM.x)/INSTANCE_CUSTOM.y,0.,1.);
    float seconds = age*INSTANCE_CUSTOM.y;
    float diameter = INSTANCE_CUSTOM.z;
    powder = step(.12,diameter);
    vec3 velocity = MODELVIEW_MATRIX[0].xyz;
    vec3 up = MODELVIEW_MATRIX[1].xyz;
    vec3 drift = seconds*(velocity-up*dot(velocity,up)*age);
    float size = diameter*mix(1.,.24+1.15*age,powder);
    VERTEX = MODELVIEW_MATRIX[3].xyz + drift + VERTEX*size;
    opacity = mix(.91,.38,powder)*smoothstep(.0,.065,age)*(1.-smoothstep(.16,1.,age));
}

void fragment() {
    vec2 q = 2.*UV-1.;
    float r = dot(q,q);
    vec3 haze = mix(vec3(.24,.22,.32),vec3(1.65,1.49,1.32),smoothstep(.36,.68,1.-UV.y));
    ALBEDO = dust_tint*mix(vec3(1.9,1.76,1.54),haze,powder);
    ALPHA = opacity*mix(1.-smoothstep(.25,.92,r),exp(-4.4*r),powder);
}
