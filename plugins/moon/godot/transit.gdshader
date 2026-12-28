shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, cull_disabled;
uniform float cover;
uniform float progress;
uniform float bank;
uniform bool outbound = false;
uniform float crossing = 0.;
uniform sampler2D field : filter_linear_mipmap, repeat_enable;
uniform sampler2D land : filter_linear_mipmap, repeat_enable;

// Camera-space layers. The nebula barely turns, the near wisps slide
// across it and the fastest stars stretch along the rocket's heading.
float dust(vec2 p) {
    vec2 f = fract(p);
    return textureLod(field,(floor(p)+.5+f*f*(3.-2.*f))/256.,0.).r;
}

float cloud(vec2 p) {
    float n = 0.;
    float gain = .54;
    for (int i=0;i<6;i++) {
        n += dust(p)*gain;
        p = mat2(vec2(1.6,1.32),vec2(-1.32,1.6))*p + 15.;
        gain *= .49;
    }
    return n;
}

vec3 streams(vec2 p, float scale, float speed, float shutter, float pixels) {
    p.x += progress*speed;
    vec2 v = p*vec2(scale*.22,scale);
    vec4 seed = textureLod(field,(floor(v)+.5)/256.,0.);
    vec2 spread = outbound ? vec2(.72,.90) : vec2(.65,.93);
    vec2 uv = (fract(v)-.5-(seed.xy-.5)*spread)*vec2(4.54545,1.);
    float tail = shutter*(.15+.85*seed.z*seed.z)*cover;
    vec2 point = vec2(max(abs(uv.x)-tail,0.),uv.y);
    float size = scale/pixels*(.49+.68*seed.y);
    float d = dot(point,point)/(size*size);
    float shine = exp(-d*.88)+.065*exp(-d*.046);
    shine *= .07+.93*smoothstep(-1.,.78,uv.x/max(.001,tail));
    vec3 ice = mix(vec3(.26,.56,1.),vec3(1.,.81,.56),seed.x);
    float visible = outbound ? step(.77,seed.w) : step(.68,seed.y);
    return ice*shine*(.7+seed.z*seed.z*3.9)*visible;
}

vec3 blue_planet(vec3 sky, vec2 q, float edge) {
    float r = length(q);
    if (r>1.36) return sky;
    vec3 halo = vec3(.06,.49,1.);
    sky += halo*(.28*exp(-11.*abs(r-1.))+.31*exp(-48.*abs(r-1.)));
    if (r>1.+edge) return sky;
    vec3 n = vec3(q.x,-q.y,sqrt(max(0.,1.-r*r)));
    vec2 map = vec2(atan(n.x,n.z)/6.283185+.42+crossing*.1,.5-asin(clamp(n.y,-1.,1.))/3.141593);
    float shore = texture(land,map).r;
    float terrain = cloud(map*vec2(30.,18.)+vec2(9.,34.));
    vec3 sea = mix(vec3(.015,.16,.51),vec3(.035,.56,.75),clamp(terrain*.81+shore*.24,0.,1.));
    vec3 ground = mix(vec3(.09,.40,.25),vec3(.75,.67,.37),smoothstep(.29,.72,terrain));
    vec3 surface = mix(sea,ground,smoothstep(.32,.72,shore));
    float clouds = cloud(map*vec2(15.,27.)+vec2(crossing*1.1,5.*terrain));
    surface = mix(surface,vec3(.94,.99,1.02),smoothstep(.50,.72,clouds)*.91);
    float sun = dot(n,normalize(vec3(-.69,.46,.55)));
    vec3 globe = surface*(.10+.99*max(0.,sun)) + vec3(.011,.026,.061);
    globe += halo*pow(r,7.)*(.17+.50*max(0.,sun));
    return mix(globe,sky,smoothstep(1.-edge,1.+edge,r));
}

float crater(vec2 p) {
    vec3 key = textureLod(field,(floor(p)+.5)/256.,0.).rgb;
    vec2 offset = fract(p)-.5-(key.xy-.5)*.27;
    float r = length(offset)/(.13+.17*key.z);
    float rim = smoothstep(.78,.93,r)*(1.-smoothstep(.98,1.18,r));
    float hollow = (1.-smoothstep(.27,.90,r))*(.11+.14*key.z);
    return rim*(.12+.65*dot(offset,vec2(.58,.82)))-hollow;
}

vec3 lunar_disc(vec3 sky, vec2 q, float edge) {
    float r = length(q);
    if (r>1.16) return sky;
    sky += vec3(.69,.73,.94)*.11*exp(-28.*abs(r-1.));
    if (r>1.+edge) return sky;
    vec3 n = vec3(q.x,-q.y,sqrt(max(0.,1.-r*r)));
    vec2 map = vec2(atan(n.x,n.z)/6.283185+.47-crossing*.07,.5-asin(clamp(n.y,-1.,1.))/3.141593);
    float rock = cloud(map*14.+53.);
    float mare = smoothstep(.39,.65,rock);
    float relief = crater(map*14.+vec2(27.,45.))*.60+crater(map*42.+81.)*.32;
    float ash = mix(.37,.84,mare)+relief+(dust(map*105.)-.5)*.073;
    float sun = dot(n,normalize(vec3(-.71,.52,.47)));
    vec3 soil = mix(vec3(.38,.45,.65),vec3(1.07,1.00,.88),smoothstep(-.23,.72,sun));
    vec3 globe = soil*ash*(.22+.88*max(0.,sun));
    globe += vec3(.51,.58,.78)*pow(r,10.)*.16*smoothstep(-.05,.4,sun);
    return mix(globe,sky,smoothstep(1.-edge,1.+edge,r));
}

vec3 orbital_sky(vec2 p, vec2 flow, float aspect, float pixels) {
    float lift = exp(-1.8*dot(p+vec2(.26,.34),p+vec2(.26,.34)));
    vec3 sky = vec3(.004,.009,.039) + vec3(.012,.039,.097)*lift;
    sky += streams(flow,79.,.13,.014,pixels)*.51;
    sky += streams(flow,27.,1.02,.25,pixels)*.55+streams(flow,11.,3.1,.76,pixels)*.28;

    // The departure horizon recedes below the rocket while the Moon
    // drifts down and grows into the landing view.
    float away = smoothstep(.06,.86,crossing);
    float earth_radius = mix(.65,.13,away);
    vec2 earth_at = vec2(mix(-.34,-.38,away)*aspect,mix(.55,.26,away));
    vec3 earth = blue_planet(sky,(p-earth_at)/earth_radius,.85/(pixels*earth_radius));
    sky = mix(sky,earth,1.-smoothstep(.65,.93,crossing));
    float near = smoothstep(.17,.98,crossing);
    float moon_radius = mix(.115,.69,near*near);
    vec2 moon_at = vec2(mix(.31,.36,near)*aspect,mix(-.24,.12,near));
    return lunar_disc(sky,(p-moon_at)/moon_radius,.85/(pixels*moon_radius));
}

vec4 reentry(vec2 p, vec2 flow) {
    vec2 wind = flow * vec2(4.7,10.) + vec2(progress * 7.9,progress * 2.2);
    float billows = cloud(wind);
    float streaks = cloud(wind * vec2(.49,1.76) + vec2(progress * 11.8,12.));
    float thickness = billows * .78 + streaks * .22;
    float front = flow.x * mix(.63,-.56,smoothstep(.51,.65,crossing)) + .64 * (thickness - .5);
    float edge = cover * 1.05 - .49 + front;
    float density = smoothstep(-.15,.14,edge);
    float rim = exp(-abs(edge + .015) * 17.) * (1. - smoothstep(.82,1.,cover));
    float sun = exp(-abs(p.y + .14 - .22 * p.x) * 4.9);
    vec3 shade = mix(vec3(.22,.44,.65),vec3(.82,.55,.36),sun);
    vec3 vapor = mix(shade,vec3(1.22,1.14,1.00),smoothstep(.29,.71,thickness));
    vapor += vec3(.68,.25,.055) * rim * (.48 + streaks);
    float solid = smoothstep(.72,1.,cover);
    return vec4(vapor,mix(density,1.,solid) * smoothstep(0.,.11,cover));
}

void fragment() {
    float pixels = VIEWPORT_SIZE.y;
    float aspect = VIEWPORT_SIZE.x/pixels;
    vec2 p = (SCREEN_UV-.5)*vec2(aspect,1.);
    vec2 ahead = vec2(sin(bank),-cos(bank));
    vec2 flow = vec2(dot(p,ahead),dot(p,vec2(-ahead.y,ahead.x)));
    if (outbound) {
        ALBEDO = orbital_sky(p,flow,aspect,pixels);
        ALPHA = cover;
    } else {
        vec4 vapor = reentry(p,flow);
        ALBEDO = vapor.rgb;
        ALPHA = vapor.a;
    }
}
