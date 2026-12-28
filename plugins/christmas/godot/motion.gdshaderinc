// Masks in the second texture coordinate identify parts with a common
// pivot. Share the exact same poses with the camera cutaway pass.
instance uniform float door_open = 0.;
uniform bool animate = false;
uniform vec2 hands = vec2(.63, -.86);
varying flat int tag;
varying vec3 local;
varying float pulse;

mat2 turn(float a) {
    return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
    tag = int(round(UV.x * 32.));
    local = VERTEX;
    float seed = dot(MODEL_MATRIX[3].xz, vec2(.81, .37));
    float t = animate ? TIME : 0.;
    float phase = animate ? seed + t * 1.64 : 0.;
    int joint = int(round(-UV.y));
    pulse = 1.;
    if (joint == 1) {
        vec2 hinge = vec2(-.57, 2.16);
        mat2 swing = turn(-1.45 * door_open);
        VERTEX.xz = hinge + swing * (VERTEX.xz - hinge);
        NORMAL.xz = swing * NORMAL.xz;
    } else if (joint == 2 || joint == 9) {
        vec3 pivot = joint == 2 ? vec3(0., 1.1, .32) : vec3(0., .92, 0.);
        vec3 p = VERTEX - pivot;
        mat2 swivel = turn(.195 * sin(phase * .79));
        mat2 nod = turn(joint == 2 ? -.17 * pow(max(0., sin(phase)), 4.) : .047 * sin(phase));
        p.yz = nod * p.yz;
        p.xz = swivel * p.xz;
        NORMAL.yz = nod * NORMAL.yz;
        NORMAL.xz = swivel * NORMAL.xz;
        VERTEX = p + pivot;
    } else if (joint == 3 || joint == 5) {
        vec2 pivot = joint == 3 ? vec2(0., -.52) : vec2(0.);
        mat2 arc = turn(joint == 3 ? .46 * sin(phase * 3.) : -t * .98);
        VERTEX.xz = pivot + arc * (VERTEX.xz - pivot);
        NORMAL.xz = arc * NORMAL.xz;
    } else if (joint > 0) {
        vec2 pivot = vec2(0., 1.684);
        float angle = hands.x;
        if (joint == 4) {
            pivot = vec2(round(local.x / .193) * .193, .553);
            angle = .098 * sin(phase * 1.64 + pivot.x * 7.);
        } else if (joint == 6) {
            pivot.y = 1.359;
            angle = .106 * sin(phase * 2.73);
        } else if (joint == 8) {
            // The biscuit turns in its saucer without flexing the icing.
            mat2 swivel = turn(.16 * sin(phase * 1.47));
            VERTEX.xz = swivel * VERTEX.xz;
            NORMAL.xz = swivel * NORMAL.xz;
            angle = 0.;
        } else if (joint == 10) {
            angle = hands.y;
        }
        VERTEX.xy = pivot + turn(angle) * (VERTEX.xy - pivot);
        NORMAL.xy = turn(angle) * NORMAL.xy;
    }
    if (tag == 4 && animate) {
        pulse = .9 + .41 * sin(phase * 1.47 + UV.y + local.y * .15);
    } else if (tag == 8 && animate) {
        pulse = .95 + .16 * sin(phase * 6. + local.x * 23.) + .08 * cos(t * 15.);
        float tip = smoothstep(.347, .82, local.y);
        VERTEX.y += tip * .19 * (pulse - 1.);
        VERTEX.x += tip * .024 * sin(phase * 4. + local.x * 11. + local.y * 5.);
    } else if (tag == 9) {
        float age = fract(t * .52 + UV.y);
        VERTEX = (local - vec3(-.023, .231, 0.)) * (.5 + age) * sin(PI * age);
        VERTEX += vec3(-.023 + .031 * sin(6. * age), .229 + age * .17, 0.);
    } else if (tag == 10) {
        float age = fract(t * .32 + UV.y);
        float dir = t * 1.12 + UV.y * 124.4;
        float radius = (.077 + .083 * fract(UV.y * 13.7)) * sin(PI * (.17 + age * .75));
        VERTEX.xz += vec2(cos(dir), sin(dir)) * radius;
        VERTEX.y += .153 - age * .301;
    } else if (tag == 11) {
        // Three staggered bursts. Sparks rise along a common trail before
        // separating, losing speed and falling back under gravity.
        float index = floor(UV.y);
        float volley = floor(index / 32.);
        float age = fract((t + seed) / 5.4 + volley / 3. - fract(UV.y) * .055);
        float launch = min(age / .179, 1.);
        float flight = max(0., age - .179);
        float azimuth = index * 2.39996;
        float vertical = mod(index, 32.) / 15.5 - 1.;
        float radius = sqrt(max(0., 1. - vertical * vertical));
        vec3 direction = vec3(cos(azimuth) * radius, vertical, sin(azimuth) * radius);
        float size = (1. - smoothstep(.42, .64, age)) * (animate ? 1. : 0.);
        VERTEX = vec3(0., .863, 0.) + (local - vec3(0., .863, 0.)) * size;
        VERTEX += vec3((volley - 1.) * .76, 2.74 + .43 * volley, 0.) * launch * (2. - launch);
        VERTEX += direction * (1. - exp(-flight * 7.)) * 1.31;
        VERTEX.y -= 7.1 * flight * flight;
        pulse = 1.6 + 1.1 * sin(azimuth + age * 41.);
    }
}
