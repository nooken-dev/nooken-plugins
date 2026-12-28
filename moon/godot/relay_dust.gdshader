shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform float phase;
uniform float clock;
varying vec3 tint;
varying float opacity;
varying float glint;

void vertex() {
    vec4 seed = INSTANCE_CUSTOM;
    float theta = seed.x*TAU;
    float life = fract(seed.y+phase*(.85+.52*seed.z));
    float h = life*(2.5+.9*seed.w);
    float radius = .54+.43*seed.z+.25*sin(theta*3.+h*1.6+clock*4.);
    float spin = theta+life*2.4+clock*(1.8+seed.w);
    vec3 axis = vec3(cos(spin),0.,sin(spin));
    vec3 pos = axis*radius+vec3(0.,h,0.);
    vec3 drift = vec3(-axis.z*radius,1.4,axis.x*radius);
    float streak = smoothstep(.59,.97,seed.w);
    float size = .006+.026*seed.z*seed.z;
    float fade = smoothstep(.0,.16,life)*(1.-smoothstep(.57,1.,life));
    float glow = .68+.32*sin(clock*13.+theta*17.);
    // A second population erupts radially, each following its own arc.
    if (seed.x<.36) {
        float age = clamp((phase-.22-.19*seed.w)*2.22,0.,1.);
        axis = vec3(cos(theta*7.),0.,sin(theta*7.));
        float speed = 2.8*seed.y+.7;
        pos = axis*(.56+age*speed)+vec3(0.,.1+age*(3.5*seed.z+1.-age*2.),0.);
        drift = axis*speed+vec3(0.,3.5*seed.z+1.-4.*age,0.);
        fade = smoothstep(.01,.15,age)*(1.-smoothstep(.42,1.,age));
        streak = seed.w;
        size *= 1.4;
    }
    tint = mix(vec3(.42,1.74,2.34),vec3(2.7,1.16,.19),step(.59,seed.y));
    opacity = glow*fade*smoothstep(.02,.32,phase)*(1.-smoothstep(.55,.78,phase));
    glint = 1.-streak;
    vec3 eye = (MODELVIEW_MATRIX*vec4(pos,1.)).xyz;
    vec2 along = normalize((MODELVIEW_MATRIX*vec4(drift,0.)).xy+vec2(.0001));
    vec2 q = VERTEX.xy*size*vec2(1.+streak*(3.+phase*4.),1.);
    eye.xy += mat2(along,vec2(-along.y,along.x))*q;
    VERTEX = eye;
}

void fragment() {
    vec2 q = 2.*UV-1.;
    float ray = exp(-min(abs(q.x),abs(q.y))*15.)*(1.-smoothstep(.1,1.,length(q)));
    float r = dot(q,q);
    ALBEDO = tint*(exp(-4.*r)+glint*ray)+vec3(1.6)*exp(-15.*r);
    ALPHA = opacity;
}
