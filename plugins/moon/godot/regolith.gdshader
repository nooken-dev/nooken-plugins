shader_type spatial;
render_mode diffuse_burley, specular_disabled, fog_disabled;
uniform float radius;
uniform vec2 build_limit;
uniform float spacing = 0.0;
uniform sampler2D strokes : repeat_enable, filter_linear_mipmap;
varying vec3 mantle;
varying float highland;

vec2 hash(vec2 p) {
    vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.xx+q.yz)*q.zy);
}

void vertex() {
    // Relief is already in the sculpt. Use its actual height for the dust shade.
    float distance_from_core = length(VERTEX);
    mantle = VERTEX / distance_from_core;
    highland = sqrt(max(0.,distance_from_core-radius)/1.58);
}

// Smooth bowl, raised ejecta and broken outer lip. Return derivatives along
// the local meridian and parallel so the sun lights each crater consistently.
vec3 crater(vec2 p, float seed) {
    vec2 cell = floor(p);
    vec2 key = hash(cell+seed);
    vec2 delta = fract(p)-.5-(key-.5)*.25;
    float r = .065 + .221*hash(cell+17.3+seed).y;
    float d = length(delta)/r;
    float rim = 1.0-smoothstep(.015,.27,abs(d-.92));
    float inner = 1.0-smoothstep(.53,.92,d);
    float slope = smoothstep(.15,.75,d)*(1.0-smoothstep(.75,.94,d)) - .6*rim*smoothstep(.93,1.1,d);
    float weight = smoothstep(.18,.59,key.x);
    return vec3(-delta/max(length(delta),.0001)*slope*.74,.22*rim-.27*inner)*weight;
}

// Three overlapping projections of the same sphere. Longitude is used
// only for the build grid, never for the dust, dimples or their normals.
vec3 regolith(vec2 p, float fine) {
    // The same wash crosses both the mare and the ejecta. Broken edges
    // on the lip follow the rock as the player rolls the globe.
    vec4 basin = texture(strokes,p*.037);
    vec4 dust = texture(strokes,p*vec2(.164,.238)+basin.ra*.046);
    vec2 drift = (dust.ag-.5)*.025;
    vec3 marks = crater(p*.2+vec2(.92,.24)+drift,18.) + .72*crater(p*.8+drift,33.);
    marks += .36*crater(p*2.4,7.)*fine;
    float wash = dot(basin.rga,vec3(.55,.13,.32));
    float dry = dot(dust.rga-.5,vec3(.21,.26,.17));
    return vec3(marks.xy,wash+dry+marks.z-.21*highland);
}

float lines(vec2 p) {
    vec2 dist = abs(fract(p-.5)-.5) / max(fwidth(p),vec2(.00001));
    return 1.0-smoothstep(.2,1.15,min(dist.x,dist.y));
}

void fragment() {
    vec3 n = normalize(mantle);
    vec3 p = n*radius;
    float fine = 1.-smoothstep(.018,.06,length(fwidth(p)));
    vec3 w = pow(abs(n),vec3(6.));
    w /= dot(w,vec3(1.));
    vec3 a = vec3(0.), b = vec3(0.), c = vec3(0.);
    if (w.x>.0001) a = regolith(p.yz+41.,fine)*w.x;
    if (w.y>.0001) b = regolith(p.xz,fine)*w.y;
    if (w.z>.0001) c = regolith(p.xy-23.,fine)*w.z;
    vec3 slope = vec3(b.x+c.x,a.x+c.y,a.y+b.y);
    slope -= dot(slope,n)*n;
    NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*slope);
    // Vary graphite to chalk in value only. Keep the survey's contact
    // shading and let the light supply the cool colour of the shadows.
    float value = a.z+b.z+c.z;
    float soil = mix(.205,.633,smoothstep(.02,.87,value));
    ALBEDO = (vec3(soil)+vec3(0.,.004,.026))*(2.*COLOR.rgb);
    ROUGHNESS = 1.;
    if (spacing > 0.) {
        vec2 map = vec2(atan(n.x,n.y),asin(clamp(n.z,-1.0,1.0)))*radius;
        float limit = min(build_limit.x-abs(map.x),build_limit.y-abs(map.y));
        float grid = .15*lines(map/spacing)+.26*lines(map/2.);
        grid *= 1.0-smoothstep(.02,.18,length(fwidth(map)));
        EMISSION = vec3(.73,1.,.91)*grid*step(0.,limit) +
            vec3(1.,.47,.09)*(1.-smoothstep(.02,.085,abs(limit)));
    }
}
