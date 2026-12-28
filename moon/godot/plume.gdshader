shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never;
void fragment(){
    // The Jet UV map runs from 0 to 0.5 down the flame and reserves the rest for the caps.
    float t = UV.y;
    ALBEDO = mix(vec3(6.,5.,2.4),vec3(3.,.34,.006),smoothstep(.1,.8,t));
    ALPHA = .93*(1.-smoothstep(.58,1.,t));
}
