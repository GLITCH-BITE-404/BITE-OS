#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float gap;
    float amount;
    float seed;
    vec4 edgeColor;
};
layout(binding = 1) uniform sampler2D source;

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

vec4 tap(vec2 uv) {
    float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
    return texture(source, clamp(uv, 0.0, 1.0)) * inside;
}

void main() {
    vec2 uv = qt_TexCoord0, px = uv * itemSize;
    float t = 1.0 - clamp(gap, 0.0, 1.0), live = smoothstep(0.0, 0.04, gap);
    float front = t * 1.75;
    vec4 col = vec4(0.0);
    float bs = 19.0, glow = 0.0;
    vec2 cell = vec2(0.0);
    for (int i = 0; i < 4; i++) {
        cell = floor(px / bs);
        float at = ((cell.x + 0.5) * bs / itemSize.x) * 0.72 + hash2(cell + 2.7) * 0.28;
        float lv = (front - at) * 4.6;
        glow = lv - float(i);
        if (lv < float(i) + 1.0) break;
        bs = i == 2 ? 1.0 : bs * 0.5;
        if (i == 3) glow = 9.0;
    }
    vec2 mid = (cell + 0.5) * bs / itemSize;
    if (gap < 0.004 || bs <= 1.0) col = tap(uv);
    else {
        float born = bs > 18.0 ? smoothstep(0.0, 0.55, glow) : 1.0;
        vec2 f = abs(fract(px / bs) - 0.5) * 2.0;
        float sq = 1.0 - smoothstep(born - 1.6 / bs, born, max(f.x, f.y) * 1.02);
        vec4 c = (tap(mid) * 2.0 + tap(mid + vec2(bs * 0.3) / itemSize) + tap(mid - vec2(bs * 0.3) / itemSize)) * 0.25;
        float a = tap(uv).a;
        c.rgb = c.rgb / max(c.a, 0.01) * a;
        c.a = a;
        float fresh = exp(-max(fract(max(glow, 0.0)), 0.0) * 3.2);
        c.rgb = mix(c.rgb, mix(edgeColor.rgb, vec3(1.0), 0.25) * a, fresh * 0.55 * live);
        c.rgb *= 1.0 + 0.22 * (0.5 - fract(px.y / bs));
        col = c * sq * step(0.0, glow);
    }
    float ca = 8.0 * amount * amount / max(itemSize.x, 1.0);
    if (amount > 0.01) col = vec4(tap(uv + vec2(ca, 0.0)).r, col.g, tap(uv - vec2(ca, 0.0)).b, col.a);
    fragColor = col * qt_Opacity;
}
