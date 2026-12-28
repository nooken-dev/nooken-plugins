shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

// Draw after opaque scenery, before transparent glass, motes and the HUD.
// The firmament is at infinity for focus purposes, even at the horizon.
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 lens; // centre depth, sharp half-width, ramp in metres, maximum radius
const int TAPS = 10;

void vertex() {
    POSITION = vec4(VERTEX.xy*2.,1.,1.);
}

float metres(vec2 p, vec2 projection) {
    float z = textureLod(depths,p,0.).r;
    return 1./max(.00001,z*projection.x+projection.y);
}

void fragment() {
    vec2 proj = vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
    float z = metres(SCREEN_UV,proj);
    float gap = z-lens.x;
    float far_blur = smoothstep(lens.y,lens.y+lens.z,gap);
    float radius = lens.w*far_blur;
    if (z>65. || radius<.28) discard;

    // A stable, full-resolution disk. Reject samples across silhouettes
    // so the sky, the player and foreground colours cannot leak together.
    vec3 sum = textureLod(scene,SCREEN_UV,0.).rgb;
    float weight = 1.;
    vec2 ray = vec2(1.,0.);
    for (int i=0; i<TAPS; ++i) {
        float t = (float(i)+.5)/float(TAPS);
        vec2 uv = SCREEN_UV + ray*(sqrt(t)*radius)/VIEWPORT_SIZE;
        float sample_z = metres(uv,proj);
        float w = 1.-smoothstep(.35,1.6,abs(sample_z-z));
        vec3 color = textureLod(scene,uv,0.).rgb;
        sum += color*w;
        weight += w;
        ray = mat2(vec2(-.737369,.675490),vec2(-.675490,-.737369))*ray;
    }
    ALBEDO = sum/weight;
    ALPHA = smoothstep(.28,.8,radius);
}
