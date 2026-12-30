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
    vec2 px = qt_TexCoord0 * itemSize;
    float g = clamp(gap, 0.0, 1.0), live = smoothstep(0.0, 0.04, g);
    vec2 dir = normalize(vec2(1.0, -0.20)), nrm = vec2(-dir.y, dir.x);
    vec2 q = px - itemSize * vec2(0.5, 0.52);
    float side = dot(q, nrm), away = g * g * itemSize.x * 0.62, open = g * 13.0;
    vec4 col = vec4(0.0);
    float edge = 1e4;
    for (int i = 0; i < 2; i++) {
        float s = i == 0 ? -1.0 : 1.0;
        vec2 off = dir * away * s + nrm * open * s, p = q - off;
        float e = dot(p, nrm) * s;
        if (e < -0.7) continue;
        vec4 c = tap((p + itemSize * vec2(0.5, 0.52)) / itemSize) * smoothstep(-0.7, 0.7, e);
        c.rgb += mix(edgeColor.rgb, vec3(1.0), 0.6) * exp(-e / 1.6) * c.a * live * 0.9;
        c.rgb *= 1.0 - 0.35 * exp(-e / 14.0) * live;
        col = c + col * (1.0 - c.a);
    }
    float run = (1.0 - g) * 1.5 - 0.25, along = dot(q, dir) / itemSize.x + 0.5;
    float gleam = exp(-pow((along - run) * 7.0, 2.0)) * exp(-abs(side) / 1.4) + exp(-pow((along - run) * 13.0, 2.0)) * exp(-abs(side) / 7.0) * 0.4;
    float m = tap(qt_TexCoord0).a;
    col += vec4(mix(edgeColor.rgb, vec3(1.0), 0.75), 1.0) * gleam * live * m;
    col.rgb += mix(edgeColor.rgb, vec3(1.0), 0.5) * exp(-abs(side) / 2.0) * clamp(amount, 0.0, 1.0) * col.a;
    fragColor = min(col, vec4(1.0)) * qt_Opacity;
}
