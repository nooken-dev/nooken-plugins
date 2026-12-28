shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, shadows_disabled, fog_disabled;
#include "res://plugins/external/christmas/motion.gdshaderinc"

void fragment() {
    ALPHA = 0.;
}
