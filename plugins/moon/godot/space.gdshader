shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

#include "res://plugins/external/moon/comet.gdshaderinc"

uniform float elapsed = 0.;
uniform int weather = 0; // Clear, Rain, Snow
uniform bool still = false;
uniform mat3 comet_axes;
uniform vec4 comet;   // position and tangent on the sky at the start of the pass
uniform vec4 passage; // projection, seconds, opacity, colour variation
uniform bool porthole = false;
uniform bool above_hull = false;
uniform float port_yaw = 0.0;
uniform sampler2D land : filter_linear_mipmap, repeat_enable;
uniform sampler2D strokes : filter_linear_mipmap, repeat_enable;
uniform vec4 approach; // Earth direction and apparent radius during flight
varying vec3 direction;
void vertex() {
    direction = VERTEX;
    if (porthole) {
        direction = vec3(.315+VERTEX.x*.69,.124-VERTEX.z*.69,-1.);
        float c = cos(port_yaw);
        float s = sin(port_yaw);
        direction.xz = mat2(vec2(c,s),vec2(-s,c))*direction.xz;
    }
}

// Shared lattice corners must hash identically from either neighbouring cell.
vec3 random_cell(ivec2 p) {
    vec3 q = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    q += dot(q,q.yxz+33.33);
    return fract((q.xxy+q.yzz)*q.zyx);
}

float noise(vec2 p) {
    ivec2 id = ivec2(floor(p));
    vec2 f = fract(p);
    f = f*f*(3.-2.*f);
    return mix(mix(random_cell(id).x,random_cell(id+ivec2(1,0)).x,f.x),
               mix(random_cell(id+ivec2(0,1)).x,random_cell(id+ivec2(1)).x,f.x),f.y);
}

vec3 stars(vec2 p, float density, float power) {
    vec3 key = random_cell(ivec2(floor(p)));
    vec2 local = (fract(p)-.15-.7*key.xy)/max(fwidth(p),vec2(.00001));
    float rare = smoothstep(.955,.998,key.z);
    float size = .65+rare*1.3;
    float d = length(local)/size;
    float core = 1.-smoothstep(.25,1.38,d);
    float glint = max(0.,1.-abs(local.x*local.y)*.68)*max(0.,1.-d*.21);
    float pulse = .81+.19*sin(key.x*290.+elapsed*(1.1+key.y));
    return mix(vec3(.55,.74,1.),vec3(1.,.87,.62),key.x) * pulse * step(density,key.z) *
        power * ((.32+rare)*core+rare*(glint*.6+.23/(1.+d*d)));
}

#include "res://plugins/external/moon/earth_weather.gdshaderinc"

// Ray against a lit globe. Oceans darken toward the terminator, with
// separate layers for coastal water, wind-bent clouds and the blue limb.
vec3 earth(vec3 bg, vec3 ray) {
    vec3 centre = normalize(approach.w > 0. ? approach.xyz : EARTH);
    vec3 east = normalize(cross(centre,vec3(0,1,0)));
    vec3 north = cross(east,centre);
    float radius = approach.w > 0. ? approach.w : LIMB;
    vec2 q = vec2(dot(ray,east),dot(ray,north))/radius;
    float r = length(q);
    if (r>2.6 || dot(centre,ray)<0.) return bg;
    float t = still ? 0. : (porthole ? TIME : elapsed);
    vec3 sky_light = vec3(0.);
    vec3 halo = vec3(.041,.63,.96);
    if (weather==2) {
        halo = vec3(.028,.37,.83);
        sky_light = polar_lights(q,r,t);
    } else if (weather==1) {
        halo = mix(halo,vec3(.32,.10,.71),smoothstep(-.5,.6,q.x-q.y));
        vec2 dawn = q-vec2(.915,-.404);
        float glow = .48+.26*sin(t*2.+sin(t*1.7));
        sky_light = vec3(1.54,.34,.015)*glow*exp(-dot(dawn,dawn)*3.5-6.*abs(r-1.));
        sky_light += vec3(2.5,.87,.21)*exp(-39.*abs(r-1.)-3.*dot(dawn,dawn));
    }
    float limb = abs(r-1.);
    bg += halo*(.12*exp(-3.*limb)+.73*exp(-21.*limb));
    if (r>1.01) return bg+sky_light;
    vec3 n = vec3(q,sqrt(max(.0,1.-r*r)));
    float sun = dot(n, normalize(vec3(-.76,.47,.48)));
    vec3 globe = vec3(n.x*.95-n.y*.31,n.x*.31+n.y*.95,n.z);
    vec2 uv = vec2(atan(globe.x,globe.z)/6.283185+.537, .57-asin(clamp(globe.y,-1.,1.))/3.14159);
    vec2 f = uv*vec2(40.,24.);
    vec4 brush = texture(strokes,uv*vec2(4.,3.)+vec2(elapsed*.002,0.));
    float winds = brush.r;
    float detail = .65*brush.a+.35*brush.g;
    float coast = texture(land,uv+vec2(detail-.5,winds-.5)*.012).r;
    vec3 water = mix(vec3(.007,.083,.347),vec3(.024,.66,.647),.73*winds+.46*coast);
    vec3 fields = mix(vec3(.081,.39,.156),vec3(.781,.63,.183),smoothstep(.46,.87,winds+.2*detail));
    float land_mask = smoothstep(.25,.65,coast);
    vec3 base = mix(water,fields,land_mask);
    f.y += sin(f.x*1.8+f.y*.6+winds*5.)*.25;
    float mist = texture(strokes,f*vec2(.14,.36)+winds*.17+vec2(elapsed*.008,0.)).r*.64+detail*.36;
    float cover = smoothstep(.51,.68,mist)*.92;
    if (weather==1) {
        cover *= smoothstep(.32,.85,length(q+vec2(.29,.22)));
    } else if (weather==2) {
        sky_light += ice_sheets(globe,t,land_mask,base);
        cover *= .42;
    }
    base = mix(base,vec3(1.23,1.15,1.08),cover);
    vec3 day = base*(.06+1.42*max(sun,0.)) + vec3(.004,.02,.08);
    if (weather==1) day = superstorm(n,sun,t,day);
    vec3 rim = weather==0 ? vec3(.13,.54,1.) : halo+vec3(.075,.19,0.);
    day += (rim+max(0.,sun)*.94)*pow(r,7.)*.79;
    day += vec3(.39,1.07,1.26)*smoothstep(.945,1.,r);
    return mix(day,bg,smoothstep(.985,1.01,r))+sky_light;
}

vec3 flyby(vec3 d) {
    vec3 ray = comet_axes*d;
    if (ray.z >= -.05) return vec3(0.);
    vec2 v = ray.xy*(passage.x/-ray.z)-comet.xy;
    float x = -dot(v,comet.zw);
    float y = dot(v,vec2(-comet.w,comet.z));
    if (x<-.14 || x>.87 || abs(y)>.255) return vec3(0.);

    float time = passage.y;
    float back = max(0.,x);
    float r = length(v);
    vec3 ion = plasma(passage.w);
    vec3 dust = sunlit_dust(passage.w);
    // New gas rushes out from the coma. Wave crests and knots propagate
    // downstream at different speeds from the slower dust and ice.
    float born = time-2.15*back;
    float wave = sin(6.*born+back*4.+passage.w*19.);
    float curl = sin(12.*born-16.*back+.9*wave);
    float surge = outburst(born);
    float wake = smoothstep(-.009,.018,x)*(1.-smoothstep(.14,.81,back));
    wake *= smoothstep(.0,.33,born);
    vec2 flow = vec2(5.4*born+wave,y*41.);
    float shear = noise(flow+vec2(.7*curl,.8*time))-.5;
    float axis = y+back*(.032*wave+.012*curl+.046*shear);
    float width = .0023+back*(.012+.012*surge+.008*shear);
    float fork = (.003+.044*back)*sin(5.*born+1.7*wave+shear);
    float branch = .06*back*(.62+.42*curl+shear);
    float spine = exp(-abs(axis)/width);
    float filament = exp(-abs(axis+fork)*1.95/width)+exp(-abs(axis-branch)*2.1/width);
    float packet = 1.+.32*curl+.68*surge;
    vec3 light = ion*wake*(spine*1.25+filament*.68)*packet;
    light += vec3(.18,.09,.66)*wake*exp(-abs(axis)*.32/width);

    // The broader fan billows, forks and thins out as material cools.
    float dust_time = time-back*4.3;
    float bend = y+.35*back*back+back*.048*sin(dust_time*4.+passage.w*9.);
    vec2 eddy = vec2(back*21.-time*5.4,bend*84.);
    float n = noise(eddy+3.*noise(eddy*.61+vec2(0.,time*1.7)));
    float swath = (.004+back*(.078+.045*outburst(dust_time)))*(.58+.65*n);
    float cloud = exp(-abs(bend)/swath);
    float strand = .57+.43*sin(bend*286.+n*6.+back*32.-time*4.);
    light += dust*cloud*(.17+.68*n+strand*.52)*wake*(1.-smoothstep(.12,.65,back));
    // The bow brightens with each jet. Wisps peel off its sunward edge.
    float jet = outburst(time);
    float rim = length(vec2(min(x,.0),y))-.012-.003*wave-.014*jet;
    float shell = exp(-abs(rim)*260.-back*31.);
    float corona = exp(-r*36.)*(.72+.64*jet);
    light += mix(ion,dust,.36+.28*wave)*(corona+shell*(.36+.67*jet));
    float star = exp(-min(abs(v.x),abs(v.y))*980.-r*55.);
    light += vec3(.77,1.,1.2)*(1.4*star+2.55*exp(-r*133.))*(1.+jet);
    light += vec3(2.5,3.2,3.7)*(1.-smoothstep(.002,.009+.003*jet,r));
    return light*passage.z*(1.-smoothstep(.17,.25,abs(y)))*smoothstep(-.14,-.093,x);
}

vec3 starscape(vec3 d, vec2 p) {
    // A ribbon of warm stardust behind an irregular, cooler foreground
    // bank. Only the wash drifts. The stars remain fixed to the globe.
    vec4 veil = texture(strokes,p*.092+vec2(.00071*elapsed,0.));
    vec4 fleck = texture(strokes,p*vec2(.158,.263)+veil.ra*.12);
    float fog = dot(veil.rga,vec3(.58,.12,.3));
    float lane = dot(d,normalize(vec3(.353,.91,.047))) + (fog-.5)*.39;
    float band = 1.-smoothstep(.0,.37,abs(lane));
    float wisps = smoothstep(.19,.91,fog+.26*(fleck.a-.5)+.16*(fleck.g-.5));
    vec3 sky = mix(vec3(.003,.006,.03),vec3(.014,.024,.068),fog);
    vec3 gas = mix(vec3(.017,.113,.163),vec3(.092,.129,.208),smoothstep(-.23,.06,lane));
    sky += gas*band*(.23+.83*wisps);
    float spine = 1.-smoothstep(.0,.092,abs(lane+.018+.092*(fleck.r-.5)));
    sky += vec3(.385,.327,.262)*spine*wisps*wisps;
    sky += stars(p*6.,.88,.89) + stars(p*16.,.89-band*.18,.29);
    return sky;
}

void fragment() {
    vec3 d = normalize(direction);
    // Blend overlapping stereographic views to avoid a vertical join
    // in the Milky Way or pinching the stars together over either pole.
    vec3 sky = vec3(0.);
    if (d.z<.35) sky = starscape(d,d.xy*12./(1.-d.z));
    if (d.z>-.35) {
        vec3 other = starscape(d,d.xy*12./(1.+d.z)+21.);
        sky = mix(sky,other,smoothstep(-.35,.35,d.z));
    }
    if (passage.z>0.) sky += flyby(d);
    // Earth is already framed by a porthole in the cabin.
    ALBEDO = above_hull ? sky : earth(sky,d);
}
