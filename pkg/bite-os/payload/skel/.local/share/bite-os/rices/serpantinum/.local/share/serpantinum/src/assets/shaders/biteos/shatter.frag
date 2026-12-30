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

vec2 site(vec2 c) { return c + 0.5 + 0.98 * (hash22(c + 3.0) - 0.5); }
void main() {
    vec2 uv = qt_TexCoord0;
    float asp = itemSize.x / itemSize.y, p = clamp(progress, 0.0, 1.0), un = scale / itemSize.y;
    float h1 = step(0.12, p) * exp(-(p - 0.12) * 26.0), h2 = step(0.36, p) * exp(-(p - 0.36) * 20.0);
    vec2 q = vec2((uv.x - 0.5) * asp, uv.y - 0.5) + vec2(sin(p * 210.0), cos(p * 170.0)) * (0.006 * h1 + 0.010 * h2);
    float tn = q.x * 7.0 + 0.5, big = 0.7 + 0.6 * hash(floor(tn) + 2.0);
    float line = (abs(fract(tn) - 0.5) * 2.0 - 0.5) * 0.105 * big + (noise(vec2(q.x * 60.0, 2.0)) - 0.5) * 0.006;
    float yl = q.y - line, side = step(0.0, yl);
    vec2 jac = vec2(6.0, 1.9), z = vec2(q.x * jac.x + q.x * abs(yl) * -3.4, yl * jac.y + side * 7.0);
    vec2 cell = floor(z), best = vec2(9.0), bc = vec2(0.0); float bd = 99.0;
    for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
        vec2 c = cell + vec2(float(i), float(j)), s = site(c); float d = dot(z - s, z - s);
        if (d < bd) { bd = d; best = s; bc = c; }
    }
    float e = 9.0;
    for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
        vec2 s = site(bc + vec2(float(i), float(j))), g = s - best; float l = length(g * jac);
        if (l > 0.0001) e = min(e, dot(0.5 * (s + best) - z, g) / l);
    }
    float el = abs(yl) * 0.72, bid = hash2(bc + side * 5.0 + 11.0);
    float run = asp * 0.56 * clamp((p - 0.02) / 0.10, 0.0, 1.0);
    float onl = 1.0 - smoothstep(run - 0.05, run, abs(q.x)); onl *= step(0.02, p);
    float grow = 0.07 * smoothstep(0.14, 0.34, p) * (0.4 + 1.2 * noise(vec2(q.x * 6.0, side * 4.0 + 1.0))) + 0.75 * clamp((p - 0.34) / 0.14, 0.0, 1.0);
    float on = smoothstep(0.0, 0.03, grow - abs(yl));
    float go = 0.49 + 0.17 * min(abs(yl) * 1.6, 1.0) + 0.12 * bid, g = clamp((p - go) / 0.19, 0.0, 1.0);
    float gap = g * g * 0.11;
    vec4 col = over(vec4(0.0), vec3(0.0), 0.15 * smoothstep(0.0, 0.3, p));
    float tilt = bid - 0.5, light = tilt * 0.24 * on * (1.0 + 2.0 * g);
    vec3 glass = mix(tint.rgb, vec3(1.0), 0.75);
    col = over(col, light > 0.0 ? glass : vec3(0.0), min(abs(light) * (light > 0.0 ? 0.8 : 2.0), 0.7));
    float dc = on > 0.01 ? e - (0.0010 * on + gap) : 9.0;
    float wl = 0.0038 * (0.6 + 0.8 * noise(vec2(q.x * 25.0, 7.0))) * (1.0 + 1.6 * h1), dl = onl > 0.01 ? el - (wl * onl + gap) : 9.0;
    float d = min(dc, dl);
    col = over(col, glass, exp(-max(dc, 0.0) / (2.0 * un)) * on * (0.10 + 0.55 * hash(bid * 40.0)) * exp(-abs(yl) * 1.2));
    col = over(col, glass, exp(-max(dl, 0.0) / (2.4 * un)) * onl * (0.65 + 0.35 * h1));
    float hole = 1.0 - smoothstep(-0.8 * un, 0.8 * un, d);
    col = over(col, behind() * (1.0 - 0.45 * (1.0 - g)), hole);
    col = over(col, behind(), smoothstep(0.88, 0.98, p));
    fragColor = col * qt_Opacity;
}
