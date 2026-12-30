#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float progress;
    float seed;
    float scale;
    vec4 tint;
    float hasDesk;
};
layout(binding = 1) uniform sampler2D desk;

float hash(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
float hash2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 hash22(vec2 p) { return vec2(hash2(p), hash2(p + 17.3)); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 9.0) * 0.3 + noise(p * 4.3 + 31.0) * 0.15; }
vec4 over(vec4 d, vec3 c, float a) { a = clamp(a, 0.0, 1.0); return vec4(c * a + d.rgb * (1.0 - a), a + d.a * (1.0 - a)); }
vec3 behind() { return hasDesk > 0.5 ? texture(desk, qt_TexCoord0).rgb : vec3(0.0); }

void main() {
    vec2 uv = qt_TexCoord0, v = (uv - 0.5) * 2.0;
    float p = clamp(progress, 0.0, 1.0), asp = itemSize.x / itemSize.y;
    float a = clamp(p / 0.36, 0.0, 1.0), b = clamp((p - 0.32) / 0.30, 0.0, 1.0), c = clamp((p - 0.60) / 0.36, 0.0, 1.0);
    float sq = 1.0 - a * a * (3.0 - 2.0 * a), nar = 1.0 - b * b * (3.0 - 2.0 * b);
    float hgt = max(sq * (1.0 - 0.10 * a * v.x * v.x), 0.0), wid = max(nar, 0.0);
    vec4 col = vec4(0.0);
    vec3 room = behind() * mix(0.28, 1.0, c * c);
    float px = 2.0 / itemSize.y;
    float dy = abs(v.y) - hgt;
    col = over(col, room, smoothstep(-px, px, dy) * step(0.001, p));
    col = over(col, room, smoothstep(0.92, 1.0, a));
    vec3 ph = mix(vec3(0.80, 0.93, 1.0), tint.rgb, 0.22);
    float boost = pow(a, 2.2);
    float sl = 0.72 + 0.28 * sin(uv.y * itemSize.y * 1.6);
    col = over(col, ph * sl, step(dy, 0.0) * boost * 0.92 * step(a, 0.999));
    float ghost = exp(-abs(v.y) * 3.2) * a * (1.0 - b) * 0.16;
    col = over(col, ph, ghost);
    float along = smoothstep(wid + 0.05 + 0.10 * b, wid - 0.02, abs(v.x));
    float y = abs(v.y) * itemSize.y * 0.5 / scale, thick = mix(5.0, 1.6, b);
    float lineOn = smoothstep(0.55, 1.0, a) * (1.0 - smoothstep(0.75, 1.0, b));
    col = over(col, ph, exp(-y / 22.0) * 0.55 * along * lineOn);
    col = over(col, vec3(1.0), exp(-y * y / (thick * thick)) * along * lineOn);
    vec2 q = v * vec2(asp, 1.0) * itemSize.y * 0.5 / scale;
    float r = length(q), dotOn = smoothstep(0.55, 0.95, b) * pow(1.0 - c, 2.0);
    col = over(col, ph, (exp(-r / (30.0 * (1.0 - 0.5 * c))) * 0.7 + exp(-abs(q.y) / 1.6) * exp(-abs(q.x) / 90.0) * 0.55) * dotOn);
    col = over(col, vec3(1.0), exp(-r * r / 42.0) * dotOn);
    fragColor = col * qt_Opacity;
}
