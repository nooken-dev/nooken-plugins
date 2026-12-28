shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D thumbnail : source_color, filter_linear_mipmap, repeat_disable;
uniform float complete : hint_range(0., 1.) = 1.;
uniform vec3 filament : source_color = vec3(1., .57, .28);

void fragment() {
    // Every contour has its own top and bottom cap. The exposed layer
    // remains a solid surface as the bed moves and the next layer appears.
    if (UV2.x > complete) discard;
    vec4 image = texture(thumbnail, UV);
    float ridge = sin(UV2.y*3.14159);
    ALBEDO = mix(filament, image.rgb, .94*image.a)*(.9 + .1*ridge);
    ROUGHNESS = .57;
    SPECULAR = .29;
}
