shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;

uniform float phase;
uniform float clock;
varying vec2 wall;

void vertex() {
    float h = VERTEX.y/3.+.5;
    float angle = UV.x*TAU;
    // Build up from the rim, then pinch the column in above the traveller.
    float lift = smoothstep(.05,.49,phase);
    float neck = smoothstep(.31,.83,phase);
    VERTEX.y = 3.*h*lift-1.5;
    VERTEX.xz *= (.96-.33*h*neck+.065*sin(h*9.-clock*17.)*neck)*smoothstep(.0,.23,phase);
    wall = vec2(angle,h);
}

void fragment() {
    float a = wall.x;
    float h = wall.y;
    float opacity = smoothstep(.04,.28,phase)*(1.-smoothstep(.56,.76,phase));
    float fade = 1.-smoothstep(.65,1.,h);
    float flow = a*2.+5.8*h-clock*6.;
    float arc = sin(flow+.26*sin(2.*a+clock*8.));
    float edge = exp(-abs(arc)*37.);
    float ribbon = exp(-abs(arc-.09)*6.)*(.5+.5*cos(a+clock*9.));
    float lift = fract(h*1.7-phase*2.6+.03*sin(3.*a+clock*3.));
    float scan = exp(-abs(lift-.5)*91.);
    float spark = pow(max(0.,cos(27.*a+sin(11.*a)+h*1.8-clock*2.)),16.);
    float beam = spark*pow(.5+.5*sin(7.*a-8.*h+clock*13.),4.);
    vec3 ice = vec3(.09,1.1,1.8);
    vec3 amber = vec3(2.1,.96,.23);
    vec3 band = mix(ice,amber,smoothstep(.34,.76,cos(flow)));
    ALBEDO = band*(edge*.96+ribbon*.47)+ice*(.037+.42*beam+exp(-35.*h)*.92);
    ALBEDO += vec3(.73,1.55,1.65)*scan;
    ALPHA = fade*opacity;
}
