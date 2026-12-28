shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// This stream is non-indexed. Barycentrics make the true triangle edges
// visible without a duplicate wire mesh, and keep line widths in pixels.
uniform vec4 pigment : source_color = vec4(0.14, 0.64, 0.53, 1.0);
uniform bool edges = false;
uniform bool rounded = false;
varying vec3 bary;

void vertex() {
    int index = VERTEX_ID % 3;
    bary = index == 0 ? vec3(1., 0., 0.) : (index == 1 ? vec3(0., 1., 0.) : vec3(0., 0., 1.));
}

void fragment() {
    vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
    face = dot(face, VIEW) < 0.0 ? -face : face;
    vec3 n = rounded ? normalize(NORMAL) : face;
    NORMAL = dot(n, face) < 0.0 ? -n : n;
    vec3 paint = pigment.rgb;
    // Glaze at the shoulder, warm bounce at the foot of the sculpture.
    float fresnel = 1.0 - max(dot(NORMAL, VIEW), 0.0);
    paint += vec3(0.042, 0.060, 0.070) * fresnel * fresnel;
    paint += vec3(0.027, 0.012, 0.004) * max(0.0, -NORMAL.y);
    if (edges) {
        vec3 widths = max(fwidth(bary), vec3(0.00001));
        vec3 coverage = smoothstep(0.20 * widths, 1.12 * widths, bary);
        float line = 1.0 - min(min(coverage.x, coverage.y), coverage.z);
        paint = mix(paint, paint * 0.072 + vec3(0.006, 0.013, 0.020), line * 0.91);
    }
    ALBEDO = paint;
    ROUGHNESS = 0.48;
    SPECULAR = 0.39;
}
