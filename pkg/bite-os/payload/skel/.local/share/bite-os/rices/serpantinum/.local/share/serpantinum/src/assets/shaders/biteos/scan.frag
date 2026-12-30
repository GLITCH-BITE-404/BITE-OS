#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    vec4 frame;
    float progress;
    float power;
    float jitter;
    float radius;
    float seed;
    float scale;
    vec4 colRed;
    vec4 colCyan;
    vec4 colMauve;
};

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
float box(vec2 p, vec2 c, vec2 h, float r) {
    vec2 q = abs(p - c) - (h - vec2(r));
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}


void main() {
    vec2 px = qt_TexCoord0 * itemSize, c = frame.xy + frame.zw * 0.5, h = frame.zw * 0.5;
    float d0 = box(px, c, h, radius), p = clamp(progress, 0.0, 1.0);
    if (d0 > 46.0 * scale) { fragColor = vec4(0.0); return; }
    float t = p * p * (3.0 - 2.0 * p), y = frame.y - 12.0 * scale + (frame.w + 24.0 * scale) * t;
    float behind = (y - px.y) / scale, in1 = 1.0 - smoothstep(-1.0, 1.0, d0), die = 1.0 - smoothstep(0.86, 1.0, p);
    vec4 col = vec4(0.0);
    float trail = step(0.0, behind) * exp(-max(behind, 0.0) / 95.0);
    vec2 g = abs(fract((px - c) / (22.0 * scale)) - 0.5) * 22.0;
    float grid = 1.0 - smoothstep(0.4, 1.3, 11.0 - max(g.x, g.y));
    vec2 node = 11.0 - g;
    float dots = 1.0 - smoothstep(1.0, 2.4, length(node));
    col = over(col, colCyan.rgb, trail * in1 * (0.05 + 0.20 * grid + 0.55 * dots) * die);
    float edge = exp(-abs(d0) / (1.2 * scale)) + 0.35 * exp(-abs(d0) / (8.0 * scale));
    col = over(col, mix(colCyan.rgb, vec3(1.0), 0.4 * trail), edge * step(0.0, behind) * (0.18 + 0.82 * trail) * (1.0 - smoothstep(0.7, 1.0, p)));
    float wide = 1.0 - smoothstep(h.x - 10.0 * scale, h.x + 40.0 * scale, abs(px.x - c.x));
    float b = abs(behind);
    col = over(col, colCyan.rgb, (exp(-b / 12.0) * 0.45) * wide * die);
    col = over(col, vec3(1.0), exp(-b * b / 2.2) * wide * die);
    fragColor = col * qt_Opacity;
}
