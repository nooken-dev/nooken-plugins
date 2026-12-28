// The rocket, teleport beam and weather share one tile of random values.
// All positions here are measured on the unit sphere, in Earth radii.
uniform sampler2D field : filter_linear_mipmap, repeat_enable;

vec3 vapor(vec2 p) {
    vec2 f = fract(p);
    return textureLod(field,(floor(p)+.5+f*f*(3.-2.*f))/256.,0.).rgb;
}

vec2 wind_turn(vec2 p, float a) {
    vec2 axis = vec2(cos(a),sin(a));
    return mat2(axis,vec2(-axis.y,axis.x))*p;
}

// Wind a turbulent field around a low-pressure centre. The eyewall turns
// faster than the trailing front. Shear tears fine wisps off the crests.
float thunderhead(vec2 p, float t) {
    float r = length(p);
    vec3 air = vapor(p*3.6-vec2(.078*t,.021*t));
    vec2 flow = p+.21*(air.xy-.5)*smoothstep(.11,.82,r);
    float shear = 5.85*exp(-2.38*length(flow))+t*.31+.18*sin(6.*r+t*.66);
    vec2 spin = wind_turn(flow,-shear);
    vec3 billow = vapor(spin*vec2(5.,11.)+t*.067);
    float front = abs(spin.y+.13*sin(spin.x*5.))+.18*(billow.x-.5);
    vec3 cell = vapor(flow*11.+billow.xy*.68);
    float wisps = vapor(spin*vec2(12.,24.)+cell.yz*.33).y;
    float crest = vapor(flow*35.+cell.xy*.68-t*.26).x;
    float cloud = .33+.26*exp(-front*front*8.)+.248*exp(-r*r*6.);
    float density = cloud+.22*(air.z-.5)+.19*(billow.y-.5)+.21*(cell.x-.5)+.13*(wisps-.5)+.12*(crest-.5);
    float wall = smoothstep(.023,.103,r+.047*(billow.x-.5));
    return smoothstep(.23,1.06,density)*wall*(1.-smoothstep(1.,1.78,r));
}

// A stepped leader splits as it travels. A shorter return stroke lights
// the inside of the storm, then the last glow spreads through the cloud.
vec3 discharge(vec2 p, float t, float density) {
    if (still) return vec3(0.);
    float cycle = floor(t/2.4);
    vec3 seed = random_cell(ivec2(int(cycle),41));
    float age = mod(t,2.4)-.32-seed.z*.66;
    if (age<0. || age>1.22) return vec3(0.);
    vec2 b = wind_turn(p,.95*(seed.x-.38))-vec2(.23,-.17+.29*seed.y);
    float u = b.x;
    float reach = smoothstep(-.08,.18,age);
    float front = smoothstep(-.12,.08,u)*(1.-smoothstep(reach-.18,reach,u));
    vec2 bolt = vec2(u,seed.y*76.);
    vec3 jag = vapor(bolt*5.)*.22+vapor(bolt*14.)*.1+vapor(bolt*34.)*.045+vapor(bolt*85.)*.02-.1925;
    float arc = b.y+.32*u-.29*u*u;
    float channel = abs(arc+jag.x);
    float split = abs(arc+mix(jag.x,jag.y,smoothstep(.28,.42,u))+.77*(u-.28))+abs(min(.0,u-.28));
    float fork = abs(arc+mix(jag.x,jag.z,smoothstep(.54,.67,u))-.7*(u-.54))+abs(min(.0,u-.54));
    float dist = min(channel,1.72*min(split,fork));
    float pulse = smoothstep(.0,.062,age)*(1.-smoothstep(.1,.33,age));
    pulse += .66*smoothstep(.23,.31,age)*(1.-smoothstep(.32,.67,age));
    float scatter = exp(-12.*arc*arc-4.*(u-.54)*(u-.54))*smoothstep(.0,.12,age)*(1.-smoothstep(.12,1.22,age));
    vec3 glow = mix(vec3(.25,.065,1.),vec3(1.78,.39,.07),exp(-dist*11.));
    return glow*(.3+density)*scatter+front*pulse*(vec3(1.65,.85,.38)*exp(-dist*27.)
        +vec3(3.5,3.7,4.3)*(1.-smoothstep(.002,.012,dist)));
}

vec3 superstorm(vec3 n, float sun, float t, vec3 ground) {
    vec3 eye = normalize(vec3(-.29+.075*sin(.27*t),-.22+.04*cos(.42*t),.93));
    vec3 east = normalize(cross(vec3(0,1,0),eye));
    vec2 p = vec2(dot(n,east),dot(n,cross(eye,east)))*2./(1.+dot(n,eye));
    // At grazing angles the crest is displaced towards the limb. Sample
    // the cloud base, the high deck and the sunward face separately.
    float low = thunderhead(p,t);
    vec2 high = p-.026*n.xy;
    float top = thunderhead(high,t);
    float sunward = thunderhead(high+vec2(-.023,.016),t);
    float slope = clamp((top-sunward)*1.2,-.5,.5);
    float mass = smoothstep(.03,.50,low*.37+top*.63);
    float lit = smoothstep(-.47,.93,sun);
    float silver = smoothstep(.26,.95,top+.69*slope);
    vec3 blue = mix(vec3(.03,.018,.102),vec3(.105,.205,.43),lit);
    vec3 crest = mix(vec3(.32,.36,.75),vec3(1.34,1.21,1.15),lit);
    vec3 cloud = mix(blue,crest,silver)+vec3(.47,.53,.59)*max(0.,slope);
    vec3 ocean = mix(vec3(.009,.14,.37),ground,smoothstep(.03,.34,length(p)));
    vec3 planet = mix(ocean,cloud,mass);
    // A second, slower sheet of lightning moves under the leading edge.
    vec2 drift = n.xy-vec2(.6+.15*cos(t*1.47),-.28+.19*sin(t*1.42));
    float heat = exp(-dot(drift,drift)*6.)*(.18+mass)*(.32+.68*pow(.5+.5*cos(3.*t),3.));
    planet += mix(vec3(.69,.08,.22),vec3(2.1,.62,.16),silver)*heat;
    return planet+discharge(p,t,top);
}

// Aurora follows the tilted magnetic poles. Integrate through successive
// shells so the near curtains cross the globe and the far ones rise
// from behind its rim. Fade from jade to violet with altitude.
vec3 polar_lights(vec2 q, float r, float t) {
    vec2 pole = wind_turn(q,.65);
    if (r>1.54 || abs(pole.y)<.20) return vec3(0.);
    vec3 light = vec3(0.);
    // Start at the first shell the ray actually hits to avoid concentric
    // steps in the light beyond the limb.
    float start = max(0.,(r-1.02)/.52);
    for (int i=0;i<14;i++) {
        float h = mix(start,1.,(float(i)+.5)/14.);
        float altitude = 1.02+h*.52;
        vec2 xy = pole/altitude;
        float z = sqrt(max(0.,1.-dot(xy,xy)));
        vec2 arc = vec2(xy.x,abs(xy.y));
        float wave = .056*sin(10.*arc.x+.68*t)+.034*sin(17.*arc.x-1.08*t);
        float lat = arc.y*.93+.36*z+wave;
        float fold = exp(-435.*(lat-.778)*(lat-.778));
        float far_side = arc.y*.93-.36*z+wave;
        fold += smoothstep(.99,1.04,r)*exp(-310.*(far_side-.72)*(far_side-.72));
        float rays = vapor(vec2(arc.x*56.+t*.72,arc.y*4.)).r;
        vec3 hue = mix(vec3(.004,1.34,.46),vec3(.44,.027,1.18),smoothstep(.10,.62,h));
        light += hue*fold*(.17+.83*rays)*(1.-h);
    }
    return light*(1.-start)*(.13+.21*smoothstep(.91,1.1,r));
}

// Broken ice shelves, wind-carved snow ridges and channels of blue
// water under the pack. The equator is the last stretch of open ocean.
vec3 ice_sheets(vec3 globe, float t, float land_mask, inout vec3 ground) {
    vec2 p = globe.xy*(1.+.48*(1.-globe.z));
    vec3 floe = vapor(p*5.);
    vec2 split = p+.17*(floe.yz-.5)+.016*(vapor(p*36.).xy-.5);
    vec3 grain = vapor(split*18.);
    float ridge = abs(vapor(split*9.+.29*grain.xy).r-.5);
    float veins = exp(-ridge*29.);
    float frost = abs(globe.y)+.39*(floe.x-.5)+.21*(grain.x-.5);
    float pack = smoothstep(.18,.39,frost);
    float cap = smoothstep(.45,.72,frost);
    float glitter = vapor(split*52.).g;
    float shelf = smoothstep(.40,.65,.52*grain.y+.3*floe.x+.18*glitter);
    vec3 sea = mix(vec3(.008,.08,.28),vec3(.008,.36,.59),.22+.72*pack);
    vec3 snow = mix(vec3(.04,.16,.35),vec3(.85,1.26,1.45),.15+.85*shelf);
    vec3 ice = mix(sea,snow,pack*(.28+.7*cap)*(1.-.53*veins));
    vec3 land_ice = mix(ground,snow,smoothstep(.04,.27,frost)*.92);
    ground = mix(ice,land_ice,land_mask);
    // High, windblown ice streams across the stationary ridges. The two
    // hemispheres carry it in opposite directions.
    vec2 wind = vec2(p.x-t*.082*sign(p.y),p.y+.075*sin(4.*p.x+t*.5));
    vec3 drift = vapor(wind*vec2(4.,19.)+floe.xy);
    float gust = drift.x*.62+vapor(wind*vec2(9.,38.)+drift.yz).y*.38;
    float spindrift = smoothstep(.48,.79,gust)*smoothstep(.09,.38,abs(p.y));
    ground = mix(ground,vec3(1.,1.4,1.65),spindrift*.51);
    float glow = .73+.33*cos(t*1.21+3.*p.y+2.*floe.x);
    return (1.-land_mask)*pack*(vec3(.01,.064,.15)+vec3(.08,.73,1.13)*veins*glow);
}
