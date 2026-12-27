#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float cell;
    float time;
    vec4 tint;
};
layout(binding = 1) uniform sampler2D glyphs;

float hash(vec2 p) {
    p = fract(p * vec2(0.1031, 0.1030));
    p += dot(p, p.yx + 33.33);
    return fract((p.x + p.y) * p.x);
}

void main() {
    vec2 pos = qt_TexCoord0 * itemSize / cell;
    vec2 id = floor(pos);
    float rows = ceil(itemSize.y / cell);
    float len = 8.0 + floor(hash(vec2(id.x, 3.0)) * 16.0);
    float span = rows + len + 6.0;
    float head = mod(time * (5.0 + hash(vec2(id.x, 7.0)) * 9.0) + hash(vec2(id.x, 11.0)) * span, span);
    float d = floor(head) - id.y;
    if (d < 0.0 || d > len) {
        fragColor = vec4(0.0);
        return;
    }
    float g = floor(hash(id + floor(time * 1.5 + hash(id) * 9.0) * 17.0) * 64.0);
    vec2 uv = (vec2(mod(g, 16.0), floor(g / 16.0)) + fract(pos)) / vec2(16.0, 4.0);
    float a = texture(glyphs, uv).a * (d < 1.0 ? 1.0 : 0.75 * (1.0 - d / len));
    vec3 c = d < 1.0 ? vec3(0.85, 1.0, 0.82) : tint.rgb;
    fragColor = vec4(c * a, a) * qt_Opacity;
}
