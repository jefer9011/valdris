shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float chromatic_aberration : hint_range(0.0, 0.05) = 0.0;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float distortion_intensity : hint_range(0.0, 0.1) = 0.0;
uniform float murmur_intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec2 uv = SCREEN_UV;
    
    // 1. Distortion (Waves/Jitter)
    if (distortion_intensity > 0.0) {
        uv.x += sin(uv.y * 10.0 + TIME * 5.0) * distortion_intensity * 0.01;
        uv.y += cos(uv.x * 10.0 + TIME * 5.0) * distortion_intensity * 0.01;
    }
    
    // 2. Chromatic Aberration
    vec4 color;
    if (chromatic_aberration > 0.0) {
        float r = texture(SCREEN_TEXTURE, uv + vec2(chromatic_aberration, 0.0)).r;
        float g = texture(SCREEN_TEXTURE, uv).g;
        float b = texture(SCREEN_TEXTURE, uv - vec2(chromatic_aberration, 0.0)).b;
        color = vec4(r, g, b, 1.0);
    } else {
        color = texture(SCREEN_TEXTURE, uv);
    }
    
    // 3. Vignette
    float dist = distance(uv, vec2(0.5));
    float vignette = smoothstep(0.8, 0.4, dist * vignette_intensity);
    color.rgb *= mix(1.0, vignette, vignette_intensity);
    
    // 4. Murmur Tinge (Optional: subtle purple/red tint)
    if (murmur_intensity > 0.0) {
        vec3 tint = vec3(0.1, 0.0, 0.15) * murmur_intensity;
        color.rgb += tint;
    }
    
    COLOR = color;
}
