shader_type canvas_item;
render_mode unshaded;
uniform float wind_time = 0.0;

float box(vec2 p, vec2 lo, vec2 hi) {
    return step(lo.x,p.x)*step(lo.y,p.y)*step(p.x,hi.x)*step(p.y,hi.y);
}
float grass_mask(vec2 p, vec3 c) {
    float area = max(box(p,vec2(0.,655.),vec2(880.,846.)),box(p,vec2(1030.,480.),vec2(1860.,846.)));
    // Yellow/gold blades only: stone, asphalt, fence and wooden structures stay fixed.
    float gold = smoothstep(0.07,0.16,c.r-c.g)*smoothstep(0.10,0.22,c.g-c.b)*smoothstep(0.28,0.45,c.g);
    return area*gold;
}
float branch_mask(vec2 p, vec3 c) {
    float left = box(p,vec2(802.,313.),vec2(893.,416.)) * (1.-smoothstep(340.,416.,p.y));
    float right = box(p,vec2(1542.,335.),vec2(1656.,450.)) * (1.-smoothstep(365.,450.,p.y));
    float wood = (1.-smoothstep(0.22,0.34,max(c.r,max(c.g,c.b))))*smoothstep(0.015,0.05,c.r-c.b);
    return max(left,right)*wood;
}
void fragment() {
    vec2 size = 1.0/TEXTURE_PIXEL_SIZE;
    vec2 p = UV*size;
    vec4 original = texture(TEXTURE,UV);
    float wave = sin(wind_time*1.65+p.x*0.018)+0.35*sin(wind_time*2.7+p.x*0.035);
    vec2 grass_uv = UV+vec2(round(wave*1.6),0.)/size;
    vec4 grass = texture(TEXTURE,grass_uv);
    float gm = max(grass_mask(p,original.rgb),grass_mask(grass_uv*size,grass.rgb));
    float sway = sin(wind_time*1.2+p.x*0.004)*2.0;
    vec2 tree_uv = UV+vec2(round(sway),0.)/size;
    vec4 tree = texture(TEXTURE,tree_uv);
    float tm = max(branch_mask(p,original.rgb),branch_mask(tree_uv*size,tree.rgb));
    COLOR = mix(mix(original,grass,gm),tree,tm);
}
