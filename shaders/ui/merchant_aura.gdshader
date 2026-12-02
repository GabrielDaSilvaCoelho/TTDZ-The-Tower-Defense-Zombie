shader_type canvas_item;
render_mode unshaded;
uniform vec4 glow_color : source_color = vec4(1.0, 0.76, 0.20, 0.38);
void fragment() {
    vec2 pixel = TEXTURE_PIXEL_SIZE;
    float halo = 0.0;
    for (int x = -2; x <= 2; x++) {
        for (int y = -2; y <= 2; y++) {
            vec2 offset = vec2(float(x), float(y)) * pixel;
            halo = max(halo, texture(TEXTURE, UV + offset).a);
        }
    }
    float center = texture(TEXTURE, UV).a;
    COLOR = vec4(glow_color.rgb, max(0.0, halo - center) * glow_color.a);
}


