shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, shadows_disabled;
void fragment() {
    // A fractional power of a negative base produces NaNs which spread
    // to neighbouring pixels in a bokeh gather, especially with MSAA.
    float rim = pow(1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.5);
    vec3 half_angle = normalize(VIEW+vec3(-.74,1.14,.1));
    float glint = smoothstep(.984,.996,dot(NORMAL,half_angle));
    ALBEDO = mix(vec3(.24,.72,.94),vec3(1.5,1.9,2.),min(1.,rim+glint));
    ALPHA = min(.88,.013+.51*rim+.28*glint);
}
