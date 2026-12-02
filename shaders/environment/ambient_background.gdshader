shader_type canvas_item;
render_mode unshaded;

uniform float smoke_strength : hint_range(0.0, 20.0) = 13.0;
uniform float smoke_speed : hint_range(0.0, 3.0) = 1.3;
uniform float motion_speed : hint_range(0.0, 2.0) = 1.0;
uniform float sway_strength : hint_range(0.0, 3.0) = 1.0;
uniform float ambient_time = 0.0;

// Spatial corridors follow the four plumes, not the skyline's colors.
// Each base fades out ABOVE buildings so both source and destination stay safe.
// Each column now sways sideways on its own rhythm (phase/amp), more at the top,
// so the route changes over time instead of repeating the same path.
float plume(vec2 p, float top, float bottom, float top_x, float bottom_x, float radius, float phase, float amp) {
    float k = clamp((p.y - top) / (bottom - top), 0.0, 1.0);
    float t = ambient_time * motion_speed;
    float sway = amp * sway_strength * k
        * (0.65 * sin(t * 0.9 + phase + p.y * 0.031)
         + 0.35 * sin(t * 0.43 + phase * 1.7 + p.y * 0.013));
    float center = mix(top_x, bottom_x, k) + sway;
    float width = mix(radius, radius * 0.38, k) * (1.0 + 0.12 * sin(t * 0.7 + phase));
    return (1.0 - smoothstep(width, width + 12.0, abs(p.x - center)))
        * smoothstep(top - 12.0, top + 5.0, p.y)
        * (1.0 - smoothstep(bottom - 35.0, bottom, p.y));
}

float smoke_region(vec2 p) {
    float a = plume(p, 50.0, 172.0, 330.0, 266.0, 52.0, 0.0, 9.0);
    // The sloping roof below the first plume must remain perfectly still.
    a *= 1.0 - smoothstep(228.0 - p.x * 0.19, 238.0 - p.x * 0.19, p.y);
    float b = plume(p, 35.0, 270.0, 725.0, 590.0, 59.0, 1.7, 14.0);
    float c = plume(p, 80.0, 282.0, 1375.0, 1290.0, 59.0, 3.1, 11.0);
    float d = plume(p, -15.0, 268.0, 1820.0, 1670.0, 73.0, 4.4, 17.0);
    return max(max(a,b), max(c,d));
}

float smoke_color(vec3 c) {
    float chroma = max(c.r,max(c.g,c.b)) - min(c.r,min(c.g,c.b));
    return (1.0 - smoothstep(0.06,0.10,chroma))
        * (1.0 - smoothstep(0.46,0.51,c.g));
}

// Smooth density cells travel upward; coordinates are snapped to source pixels.
float hash_cell(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float density_noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1.0,0.0)), f.x),
        mix(hash_cell(cell + vec2(0.0,1.0)), hash_cell(cell + vec2(1.0,1.0)), f.x), f.y);
}

void fragment() {
    vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
    vec2 p = floor(UV * size / 3.0) * 3.0;
    vec4 original = texture(TEXTURE, UV);
    float mask = smoke_region(p) * smoke_color(original.rgb);
    vec3 result = original.rgb;
    if (mask > 0.01) {
        // A stable sky tint avoids sampling yellow clouds into the smoke.
        vec3 sky = vec3(0.47, 0.52, 0.46);
        float t = ambient_time * motion_speed * smoke_speed;
        // Slow sideways drift that varies with height and time, so puffs wander
        // instead of rising in straight vertical columns.
        float drift = (density_noise(vec2(p.y * 0.012, t * 0.21 + p.x * 0.004)) - 0.5) * 9.0 * sway_strength;
        // Positive sampling offset in Y makes visible density move UP the image.
        vec2 flow = vec2((p.x + drift) * 0.018, (p.y + t * 18.0) * 0.018);
        float density = 0.72 * density_noise(flow)
            + 0.28 * density_noise(flow * 2.1 + vec2(4.0,t*0.12));
        float top = p.x < 450.0 ? 45.0 : (p.x < 1000.0 ? 30.0 : (p.x < 1500.0 ? 75.0 : -8.0));
        float bottom = p.x < 450.0 ? 172.0 : (p.x < 1000.0 ? 270.0 : (p.x < 1500.0 ? 282.0 : 268.0));
        float height = clamp((bottom-p.y)/(bottom-top),0.0,1.0);
        float opacity = mix(0.72, 0.98, density);
        opacity *= 1.0 - 0.45 * smoothstep(0.55,1.0,height);
        // Keep the source dense, progressively dissolve ascending puffs.
        opacity = mix(0.98,opacity,smoothstep(0.0,0.28,height));
        result = mix(original.rgb,mix(sky,original.rgb,opacity),mask);
    }
    COLOR = vec4(result,original.a);
}