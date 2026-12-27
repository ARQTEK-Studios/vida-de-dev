shader_type canvas_item;
render_mode unshaded;
uniform float abertura : hint_range(0.0,1.0) = 1.0;
void fragment() {
    float x = abs(UV.x - 0.5) * 2.0;
    float gap = abertura * (0.68 - 0.17 * x * x);
    float shadow = smoothstep(-0.003, 0.003, abs(UV.y-0.5)-gap);
    if (abertura <= 0.0001) { shadow = 1.0; }
    if (abertura >= 0.9999) { shadow = 0.0; }
    COLOR = vec4(0.0, 0.0, 0.0, shadow);
}
