shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://plugins/external/moon/comet.gdshaderinc"

uniform mat3 comet_axes = mat3(1.);
uniform vec4 passage = vec4(1.,3.,1.,0.); // projection, seconds, visibility, hue
uniform vec3 track = vec3(1.,0.,6.);       // signed horizontal span, slope, duration
varying vec3 light;
varying float opacity;
varying float haze;

void vertex() {
    vec4 seed = INSTANCE_CUSTOM;
    float time = passage.y;
    float life = .68+1.68*seed.z;
    float age = fract(time/life+seed.x);
    float dt = age*life;
    float born = time-dt;
    // Leave each grain at the curved path's actual emission point. The
    // older grains keep a little momentum even when the head changes course.
    float t = born/max(.01,track.z);
    vec2 pos = vec2(track.x*(2.*t-1.),.24+track.y*(t-.5)+.035*sin(PI*t));
    vec2 tangent = vec2(2.*track.x,track.y+.035*PI*cos(PI*t))/max(.01,track.z);
    vec2 across = normalize(vec2(-tangent.y,tangent.x)+vec2(.00001));
    float jet = outburst(born);
    float fan = seed.y*2.-1.;
    float gust = sin(born*8.7+passage.w*15.);
    float spray = (.026+.058*jet)*fan+.014*gust;
    float drift = .31*seed.w+.06;
    float fall = .021*seed.z;
    haze = step(.80,seed.w);
    vec2 velocity = tangent*drift+across*spray;
    pos += velocity*dt;
    pos.y -= fall*dt*dt;
    velocity.y -= 2.*fall*dt;

    vec2 along = normalize(velocity+vec2(.00001,0.));
    float flake = smoothstep(.9,.98,seed.z);
    float size = (.001+.0017*seed.z+.001*jet)*(.74+.26*sin(10.*time+seed.x*250.));
    vec2 span = vec2(size+length(velocity)*(.026+flake*.14),size*(1.+flake*.48));
    span = mix(span,vec2(.029,.013)*(.28+2.7*age),haze);
    vec2 p = pos + mat2(along,vec2(-along.y,along.x))*(VERTEX.xy*span*2.);
    vec3 dir = transpose(comet_axes)*normalize(vec3(p,-passage.x));
    float visible = dot(dir,normalize(EARTH))>0. ? smoothstep(LIMB,LIMB+.003,length(cross(dir,normalize(EARTH)))) : 1.;
    VERTEX = dir*105.;
    float decay = smoothstep(.0,.05,age)*(1.-smoothstep(.19,1.,age));
    opacity = visible*step(0.,born)*passage.z*decay*(.33+.95*jet+.63*seed.z);
    light = mix(sunlit_dust(passage.w),plasma(passage.w),smoothstep(-.78,.85,fan));
}

void fragment() {
    vec2 q = 2.*UV-1.;
    float r = dot(q,q);
    vec3 spark = light*exp(-4.*r)+vec3(1.,.92,.77)*exp(-14.*r)*2.2;
    ALBEDO = mix(spark,light*.085*exp(-4.*r),haze);
    ALPHA = opacity;
}
