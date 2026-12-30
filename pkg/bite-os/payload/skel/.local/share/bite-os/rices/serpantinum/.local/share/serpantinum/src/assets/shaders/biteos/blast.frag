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
    float d0 = box(px, c, h, radius), reach = 140.0 * scale * power;
    if (d0 < -5.0 * scale || d0 > reach) { fragColor = vec4(0.0); return; }
    float p = clamp(progress, 0.0, 1.0);
    vec2 q = px - c, e = clamp(q, -h + radius, h - radius), n = normalize(q - e + 0.0001);
    float ang = atan(n.y, n.x), s = (e.x * sign(-n.y + 0.0001) + e.y * sign(n.x)) + ang * radius * 5.0;
    float o = max(d0, 0.0);
    vec4 col = vec4(0.0);
    float sides = clamp(0.5 + 0.5 * s / max(h.x, h.y), 0.0, 1.0);
    vec3 base = mix(colMauve.rgb, colCyan.rgb, 0.5 + 0.5 * sin(sides * 9.0 + seed));
    float front = reach * 0.86 * p;
    float wave = o - front;
    float ripple = 0.55 * exp(-pow(wave / (5.0 * scale), 2.0)) + 0.35 * exp(-max(-wave, 0.0) / (20.0 * scale)) * step(wave, 0.0);
    col = over(col, mix(base, vec3(1.0), 0.45), ripple * 0.75 * pow(1.0 - p, 1.5));
    for (int k = 0; k < 2; k++) {
        float w = (k == 0 ? 9.0 : 15.0) * scale, x = s / w + float(k) * 37.0, id = floor(x), f = abs(fract(x) - 0.5) * 2.0;
        float r = hash(id * 1.3 + floor(seed) + float(k) * 11.0);
        if (r < 0.52) continue;
        float far = reach * (0.25 + 0.75 * pow((r - 0.52) / 0.48, 1.6));
        float hd = far * p, len = (26.0 + 84.0 * r) * scale * (1.0 - 0.7 * p);
        float tail = clamp((o - hd + len) / len, 0.0, 1.0) * step(o, hd);
        float thin = 1.0 - smoothstep(0.10, 0.55 * (0.35 + 0.65 * tail), f);
        col = over(col, mix(base, vec3(1.0), 0.25 + 0.75 * tail * tail), tail * tail * thin * (1.0 - p * p));
    }
    float rim = exp(-abs(d0) / (1.6 * scale)) + 0.5 * exp(-o / (11.0 * scale));
    col = over(col, mix(base, vec3(1.0), 0.7 * (1.0 - p)), rim * pow(1.0 - p, 1.3));
    fragColor = col * qt_Opacity;
}
