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
    float d0 = box(px, c, h, radius), reach = 148.0 * scale * power;
    if (d0 < -6.0 * scale || d0 > reach) { fragColor = vec4(0.0); return; }
    float p = clamp(progress, 0.0, 1.0), o = max(d0, 0.0);
    vec4 col = vec4(0.0);
    vec2 q = px - c;
    bool flat2 = abs(q.y) - h.y > abs(q.x) - h.x;
    float len2 = flat2 ? h.x : h.y, s = flat2 ? q.x : q.y, side = flat2 ? step(0.0, q.y) : 2.0 + step(0.0, q.x);
    vec2 nrm = flat2 ? vec2(0.0, sign(q.y)) : vec2(sign(q.x), 0.0), tng = flat2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    float lane = 24.0 * scale, base = floor(s / lane);
    for (int i = -4; i <= 4; i++) for (int k = 0; k < 2; k++) {
        float id = base + float(i), r = hash(id * 1.9 + side * 17.0 + float(k) * 53.0 + floor(seed));
        if (abs((id + 0.5) * lane) > len2 || r < 0.25) continue;
        float r2 = hash(id * 5.3 + side * 7.0 + float(k) * 29.0 + floor(seed)), r3 = hash(id * 3.7 + side * 3.0 + float(k) * 71.0 + floor(seed));
        vec2 from = c + nrm * (flat2 ? h.y : h.x) + tng * (id + r2) * lane;
        vec2 vel = nrm * (35.0 + 150.0 * r * r) + tng * (r3 - 0.5) * 95.0;
        float age = p * (0.75 + 0.25 * r3), a0 = max(age - 0.10 - 0.05 * r, 0.0);
        vec2 fall = vec2(0.0, 78.0);
        vec2 b = from + (vel * age + fall * age * age) * scale * power, a = from + (vel * a0 + fall * a0 * a0) * scale * power;
        vec2 ba = b - a, pa = px - a;
        float u = clamp(dot(pa, ba) / max(dot(ba, ba), 0.01), 0.0, 1.0), d = length(pa - ba * u) / scale;
        float cool = clamp(1.0 - age * (1.0 + 0.5 * r2), 0.0, 1.0), w = (0.6 + 1.3 * r2) * (0.25 + 0.75 * u);
        float body = (1.0 - smoothstep(w, w + 1.1, d)) * u * smoothstep(0.0, 0.25, cool);
        vec3 hot = mix(mix(colMauve.rgb, colCyan.rgb, r3), vec3(1.0), clamp(cool * 1.5 - 0.45, 0.0, 1.0) * u);
        col = over(col, hot, exp(-d / 5.0) * u * cool * 0.32);
        col = over(col, hot, body);
    }
    float n = fbm(px / (44.0 * scale) + seed - vec2(0.0, -p * 0.8));
    float dust = smoothstep(0.42, 0.72, n) * exp(-o / (10.0 + 60.0 * p) / scale) * smoothstep(0.0, 0.10, p) * pow(1.0 - p, 1.4);
    col = over(col, mix(vec3(0.55), colMauve.rgb, 0.45) * (0.45 + 0.8 * n), dust * 0.50 * (1.0 - col.a));
    float flash = pow(1.0 - p, 5.0);
    col = over(col, mix(colMauve.rgb, vec3(1.0), 0.65), (exp(-abs(d0) / (2.0 * scale)) + 0.45 * exp(-o / (16.0 * scale))) * flash);
    fragColor = col * qt_Opacity * smoothstep(-6.0 * scale, -1.0 * scale, d0) * (1.0 - smoothstep(reach * 0.88, reach, d0));
}
