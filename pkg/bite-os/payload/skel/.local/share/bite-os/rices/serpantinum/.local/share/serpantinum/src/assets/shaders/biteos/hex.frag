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
    float reach = 112.0 * scale * min(power, 1.2), d0 = box(px, c, h, radius);
    if (d0 < -3.0 * scale || d0 > reach + 24.0 * scale) { fragColor = vec4(0.0); return; }
    float p = clamp(progress, 0.0, 1.0), cell = 34.0 * scale;
    vec2 u = (px - c) / cell, r = vec2(1.0, 1.7320508), hh = r * 0.5;
    vec2 a = mod(u, r) - hh, b = mod(u - hh, r) - hh, g = dot(a, a) < dot(b, b) ? a : b, id = u - g;
    float dc = box(c + id * cell, c, h, radius), k = clamp(dc / reach, 0.0, 1.0);
    float rnd = hash2(floor(id * 2.0 + 0.5) + floor(seed)), rn2 = hash2(floor(id * 2.0 + 0.5) + 31.0);
    if (k >= 1.0 || rnd < k * 0.95 - 0.05) { fragColor = vec4(0.0); return; }
    float age = p * 1.55 - k * 0.62 - rnd * 0.12;
    float up = clamp(age / 0.20, 0.0, 1.0), out1 = clamp((age - 0.42 - rn2 * 0.12) / 0.26, 0.0, 1.0);
    float size = (1.0 - pow(1.0 - up, 3.0)) * (1.0 + 0.16 * sin(up * 3.14159)) * (1.0 - out1 * out1);
    if (size <= 0.02) { fragColor = vec4(0.0); return; }
    vec2 ag = abs(g);
    float hx = max(dot(ag, r * 0.5), ag.x), rim = 0.465 * size, e = (rim - hx) * cell / scale;
    float shape = smoothstep(-0.6, 0.6, e);
    float an = atan(g.y, g.x), sector = floor(an / 1.0471976 + 0.5) * 1.0471976;
    vec2 face = vec2(cos(sector), sin(sector));
    float sun = dot(face, normalize(vec2(-0.45, -0.9)));
    float bevel = 1.0 - smoothstep(2.6, 3.6, e);
    vec3 tone = mix(colMauve.rgb, colCyan.rgb, clamp(0.15 + 0.8 * rn2 * (1.0 - k) + 0.25 * k, 0.0, 1.0));
    vec3 glass = tone * (0.16 + 0.12 * rn2) + tone * 0.22 * smoothstep(0.35, -0.45, g.y);
    float sweep = dot(px - c, normalize(vec2(1.0, 0.55))) / length(h), band = exp(-pow((sweep - (p * 4.4 - 1.9)) * 3.2, 2.0));
    glass += mix(tone, vec3(1.0), 0.6) * band * 0.60;
    vec3 side = tone * (0.42 + 0.55 * sun) + vec3(1.0) * pow(clamp(sun, 0.0, 1.0), 3.0) * 0.40;
    vec3 rgb = mix(glass, max(side, tone * 0.10), bevel) + vec3(1.0) * exp(-max(age, 0.0) * 14.0) * 0.45;
    float alpha = mix(0.62, 0.95, bevel) * shape * (1.0 - 0.45 * k) * (1.0 - out1);
    vec4 col = over(vec4(0.0), vec3(0.0), exp(-max(-e, 0.0) / 3.0) * 0.30 * (1.0 - shape) * (1.0 - out1) * up);
    col = over(col, rgb, alpha);
    fragColor = col * qt_Opacity * smoothstep(-3.0 * scale, 0.0, d0);
}
