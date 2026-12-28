shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D field : filter_linear_mipmap, repeat_enable;
uniform float phase = 0.;
uniform float clock = 0.;
uniform vec3 anchor = vec3(.5,.5,.14);

vec3 field_at(vec2 p) {
    return textureLod(field,(p+.5)/256.,0.).rgb;
}

// Multiple depths of light streaks accelerate past the camera. Log radius
// makes the near streaks move faster and stretch farther than the far ones.
vec3 streaks(float angle, float distance_log, float lanes, float speed) {
    float sector = floor(angle*lanes);
    float at = distance_log*1.42-clock*speed+field_at(vec2(sector,lanes)).x;
    vec3 seed = field_at(vec2(sector,floor(at)));
    float side = abs(fract(angle*lanes)-.18-.64*seed.y);
    float trail = fract(at)-.53;
    float d = abs(trail)*mix(42.,6.,seed.z);
    float spark = exp(-19.*side-d*d)+.13*exp(-8.*side-abs(trail)*9.);
    return mix(vec3(.28,.79,1.6),vec3(1.7,.86,.26),step(.74,seed.x))*spark*seed.z*3.4;
}

vec3 crossing(vec2 dir, float r, float angle) {
    float depth = log(max(.008,r));
    float flight = depth*2.7-clock*14.;
    // Flow through a moving cross-section of luminous gases. Sample the
    // cylinder by direction so there is no seam as it wraps around.
    vec2 wall = dir*4.5+vec2(flight,11.);
    vec3 gust = field_at(wall);
    float bank = field_at(dir*7.+vec2(0.,flight)+gust.xy*1.6).x;
    float spray = field_at(dir*26.+vec2(flight*2.,0.)+gust.zy*2.8).y;
    float cloud = .75*bank+.25*spray;
    vec3 gas = mix(vec3(.032,.016,.16),vec3(.043,.48,.82),smoothstep(.29,.86,gust.y));
    gas += vec3(.44,.055,.31)*smoothstep(.62,.87,gust.z);
    gas *= (.18+2.12*cloud*cloud)*(1.-.56*smoothstep(.04,.94,r));
    gas += streaks(angle,depth,216.,6.5)+streaks(angle,depth,103.,9.3);
    float lip = r-.095+.036*(.5-gust.x);
    vec3 iris = vec3(.18,.86,1.73)*exp(-abs(lip)*28.);
    float flash = smoothstep(.71,1.,phase);
    vec3 sun = vec3(1.27,1.96,2.2)*exp(-14.*r)*(1.+2.*flash);
    sun += vec3(.69,.46,.21)*exp(-abs(dir.y*r)*188.-r*5.)*flash;
    vec3 hdr = gas*smoothstep(.02,.14,r)+iris+sun;
    return sqrt(1.-exp(-hdr*1.42));
}

void fragment() {
    vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x,1.);
    vec2 origin = mix(anchor.xy,vec2(.5),smoothstep(.32,.74,phase));
    vec2 p = (SCREEN_UV-origin)*aspect;
    float r = max(.00001,length(p));
    vec2 dir = p/r;
    float angle = atan(p.y,p.x+.000001)/TAU+.5;
    float power = smoothstep(.11,.62,phase);
    float spread = smoothstep(.49,.90,phase);
    float edge = length(aspect)*.5;
    float radius = anchor.z*(.66+.81*power)+spread*edge;
    float swirl = sin(11.*dir.y+clock*6.+1.4*sin(dir.x*16.-clock*4.));
    float surge = (.55*swirl+.45*sin(21.*dir.x-7.*clock+2.*swirl))*power;
    float d = r-radius-.016*surge;
    if (d>.23 || phase<.08) discard;

    // Refract both sides of a moving pressure front. Separate the colour
    // channels just at the crest, leaving facial detail clear at the centre.
    float outer = exp(-abs(d)*14.);
    float lip = exp(-abs(d)*49.);
    float bubble = 1.-smoothstep(-.06,.11,d);
    float magnify = min(.29,r)*bubble*power*.165;
    float ripple = sin(d*54.-clock*10.+surge)*outer;
    float warp = magnify+power*(ripple*.024+lip*.033);
    vec2 glass = SCREEN_UV-dir*warp/aspect;
    vec2 prism = dir*power*(.002*outer+.009*lip)/aspect;
    vec3 image = vec3(textureLod(scene,glass-prism,0.).r,
                      textureLod(scene,glass,0.).g,
                      textureLod(scene,glass+prism,0.).b);
    vec3 cyan = vec3(.18,.86,1.);
    vec3 gold = vec3(1.,.64,.23);
    vec3 tint = mix(cyan,gold,smoothstep(.18,.87,surge+.43*dir.x));
    float crest = exp(-abs(d)*285.)+exp(-abs(d-.034+.012*swirl)*280.)*.36;
    float pulse = smoothstep(.29,.64,phase);
    image += tint*power*(outer*.077+lip*.26+crest*(.21+.82*pulse));

    // The expanding aperture hides the actual handoff. Its centre and
    // clock remain continuous even when the two camera angles differ.
    float mask = 1.-smoothstep(-.061,.078,r+.113+.026*surge-spread*(edge+.26));
    if (mask>0.) {
        vec3 tunnel = crossing(dir,r,angle);
        image = mix(image,tunnel,mask)+tint*mask*(1.-mask)*2.35;
    }
    COLOR = vec4(image,max(mask,power*(1.-smoothstep(.07,.23,d))));
}
