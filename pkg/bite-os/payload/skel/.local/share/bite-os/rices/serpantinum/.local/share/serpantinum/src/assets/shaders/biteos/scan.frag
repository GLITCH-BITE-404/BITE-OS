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
    float behind = (y - px.y) / scale, in1 = 1.0 - smoothstep(-1.0, 1.0, d0), die = 1.0 - smoothstep(0.80, 1.0, p);
    float after = max(behind, 0.0), trail = step(0.0, behind) * exp(-after / 150.0);
    vec4 col = vec4(0.0);
    vec2 m = (px - c) / (150.0 * scale) + seed;
    float hgt = fbm(m + 0.35 * vec2(noise(m * 1.7), noise(m * 1.7 + 8.0))), lv = hgt * 17.0;
    float fw = max(fwidth(lv), 0.001), f = abs(fract(lv) - 0.5), major = step(3.5, mod(floor(lv), 4.0) + 0.5 * step(0.0, lv));
    float line = 1.0 - smoothstep(0.35, 1.25 + 0.5 * major, (0.5 - f) / fw);
    float fresh = exp(-after / 26.0);
    vec3 low = colMauve.rgb, high = colCyan.rgb, tone = mix(low, high, smoothstep(0.32, 0.68, hgt));
    col = over(col, tone * 0.55, trail * in1 * 0.10 * die);
    col = over(col, mix(tone, vec3(1.0), 0.65 * fresh), line * trail * in1 * (0.45 + 0.35 * major + 0.2 * fresh) * die);
    float edge = exp(-abs(d0) / (1.1 * scale));
    col = over(col, mix(tone, vec3(1.0), 0.4 * fresh), edge * step(0.0, behind) * (0.15 + 0.75 * trail) * die);
    float wide = 1.0 - smoothstep(h.x - 10.0 * scale, h.x + 34.0 * scale, abs(px.x - c.x));
    float b = abs(behind), bump = 0.75 + 0.5 * noise(vec2(px.x / (9.0 * scale), p * 40.0));
    col = over(col, high, exp(-b / (9.0 * bump)) * 0.42 * wide * die);
    col = over(col, mix(high, vec3(1.0), 0.85), exp(-b * b / 1.7) * wide * die);
    fragColor = col * qt_Opacity;
}
