// The sky and its detached ice fragments share one apparent limb.
const vec3 EARTH = vec3(.315,.124,-1.);
const float LIMB = .092;

vec3 plasma(float hue) {
    return mix(vec3(.06,.6,1.6),vec3(.08,1.18,1.15),hue);
}

vec3 sunlit_dust(float hue) {
    return mix(vec3(1.75,.65,.18),vec3(1.27,.38,1.36),hue);
}

// An outburst at the nucleus travels down the wake with the ejected ice.
float outburst(float time) {
    float pulse = max(0.,cos(time*4.8+.4*sin(2.4*time)));
    return pulse*pulse*pulse*pulse;
}
