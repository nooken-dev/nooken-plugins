shader_type spatial;
render_mode diffuse_burley;

void fragment() {
    vec3 body = COLOR.rgb;
    // The top UV island is centered on the print origin. A 55 mm square
    // spans 1/10 in U and 1/14 in V. The brass occupies the next UV strip.
    if (UV.y < 0.5) {
        vec2 q = (UV - vec2(0.5, 0.25)) * vec2(10.0, 14.0);
        vec2 edge = abs(fract(q + 0.5) - 0.5) / max(vec2(0.035), fwidth(q));
        float grid = (1.0 - smoothstep(0.0, 0.57, min(edge.x, edge.y))) *
            (1.0 - smoothstep(0.15, 0.56, length(fwidth(q))));
        body = mix(body, vec3(0.30, 0.52, 0.47), grid * 0.63);
    }
    ALBEDO = body;
    ROUGHNESS = (UV.y >= 0.5 && UV.y < 0.57) ? 0.34 : 0.61;
}
