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
    float reach = 118.0 * scale * min(power, 1.2);
    float d0 = box(px, c, h, radius);
    if (d0 < -3.0 * scale || d0 > reach + 20.0 * scale) { fragColor = vec4(0.0); return; }
    float p = clamp(progress, 0.0, 1.0), cell = 21.0 * scale;
    vec2 u = (px - c) / cell, r = vec2(1.0, 1.7320508), hh = r * 0.5;
    vec2 a = mod(u, r) - hh, b = mod(u - hh, r) - hh, g = dot(a, a) < dot(b, b) ? a : b, id = u - g;
    float dc = box(c + id * cell, c, h, radius);
    vec2 ag = abs(g);
    float e = 0.5 - max(dot(ag, r * 0.5), ag.x);
    float rnd = hash2(floor(id * 2.0 + 0.5) + floor(seed));
    float k = clamp(dc / reach, 0.0, 1.0);
    if (k >= 1.0 || rnd < k * 0.75) { fragColor = vec4(0.0); return; }
    float age = p * 1.7 - k * 0.75 - rnd * 0.10;
    float on = smoothstep(0.0, 0.06, age), flash = exp(-max(age, 0.0) * 7.0) * on, stay = on * (1.0 - smoothstep(0.30, 0.85, age));
    vec3 cc = mix(colCyan.rgb, colMauve.rgb, clamp(k * 1.2 + rnd * 0.3, 0.0, 1.0));
    float un = scale / cell, line = 1.0 - smoothstep(0.8 * un, 2.0 * un, abs(e - 1.6 * un));
    float inner = step(1.6 * un, e), glow = exp(-e / (4.5 * un));
    vec4 col = vec4(0.0);
    col = over(col, cc, inner * (0.10 + 0.32 * glow) * stay * (1.0 - 0.5 * k));
    col = over(col, mix(cc, vec3(1.0), 0.25 + 0.6 * flash), line * stay * (1.0 - 0.55 * k));
    col = over(col, mix(cc, vec3(1.0), 0.6), inner * flash * 0.55);
    float rim = exp(-abs(d0) / (1.4 * scale)) * (1.0 - smoothstep(0.3, 1.0, p));
    col = over(col, mix(colCyan.rgb, vec3(1.0), 0.6), rim);
    fragColor = col * qt_Opacity * smoothstep(-3.0 * scale, 0.0, d0);
}
