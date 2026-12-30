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

float rbox(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
vec3 metal(float v, float lit) {
    vec3 m = mix(vec3(0.20, 0.21, 0.25), vec3(0.93, 0.94, 0.98), clamp(lit, 0.0, 1.0));
    return mix(m, m * (tint.rgb * 0.6 + 0.55), 0.5) + v;
}
void main() {
    vec2 uv = qt_TexCoord0;
    float asp = itemSize.x / itemSize.y, p = clamp(progress, 0.0, 1.0);
    float x = (uv.x - 0.5) * asp, y = uv.y, px = 1.0 / itemSize.y;
    float t = clamp(p / 0.66, 0.0, 1.0);
    float head = mix(-0.10, 1.16, t * t * (3.0 - 2.0 * t));
    float up = max(head - 0.03 - y, 0.0), late = smoothstep(0.60, 0.96, p);
    float w = 0.30 * up * up + 0.10 * up + late * late * (asp * 0.62);
    float v = up > 0.0 ? 0.60 * up + 0.10 : 0.0, lean = sqrt(1.0 + v * v);
    float along = up > 0.0 ? head - 0.03 - (0.5 * (v * lean + asinh(v)) - 0.1001665) / 0.60 : y;
    float s = x < 0.0 ? -1.0 : 1.0, ax = abs(x), e = (ax - w) / lean;
    vec4 col = vec4(0.0);
    float open = smoothstep(0.0, 0.004, up);
    float tape = 0.034;
    col = over(col, vec3(0.0), exp(-max(e - tape, 0.0) / 0.020) * 0.55);
    float weave = 0.75 + 0.25 * sin((along + e * 0.6) * 540.0) * sin(e * 1500.0);
    vec3 cloth = mix(vec3(0.045, 0.042, 0.06), tint.rgb * 0.16, 0.5) * weave;
    float seam = (1.0 - smoothstep(0.0008, 0.0018, abs(e - 0.026))) * step(0.35, fract(along * 62.0));
    cloth += tint.rgb * 0.45 * seam;
    col = over(col, cloth, 1.0 - smoothstep(tape - px, tape + px, e));
    col = over(col, behind() * (1.0 - 0.5 * exp(min(e, 0.0) / 0.030) * (1.0 - late)), (1.0 - smoothstep(-px, px, e)) * open);
    float per = 0.0215, ph = along / per + (s < 0.0 ? 0.0 : 0.5), f = (fract(ph) - 0.5) * per;
    float pull = open * 0.006;
    vec2 q = vec2(e - 0.004 + pull * 0.0, f);
    float d = rbox(q, vec2(0.0125, 0.0047), 0.0022), knob = rbox(q + vec2(0.0095, 0.0), vec2(0.0045, 0.0064), 0.003);
    d = min(d, knob);
    float lit = 0.60 - q.y * 95.0 + 0.25 * exp(-pow((q.x + 0.004) * 260.0, 2.0));
    col = over(col, vec3(0.0), (1.0 - smoothstep(0.0, 0.004, d - 0.001)) * 0.6);
    col = over(col, metal(0.0, lit), 1.0 - smoothstep(-px * 0.6, px * 0.6, d));
    vec2 z = vec2(x, y - head);
    float taper = 0.024 + 0.010 * smoothstep(0.03, -0.035, z.y);
    float body = rbox(z, vec2(taper, 0.040), 0.013);
    float tab = max(rbox(z - vec2(0.0, 0.070), vec2(0.0125, 0.052), 0.010), -rbox(z - vec2(0.0, 0.100), vec2(0.0060, 0.012), 0.005));
    float loop1 = abs(rbox(z - vec2(0.0, 0.012), vec2(0.0085, 0.020), 0.008)) - 0.0028;
    col = over(col, vec3(0.0), exp(-max(min(body, tab), 0.0) / 0.010) * 0.55);
    float bev = smoothstep(-0.010, 0.0, body);
    col = over(col, metal(0.0, 0.62 - z.y * 6.0 - z.x * 5.0 - bev * 0.35 * sign(z.y + z.x) + 0.25 * exp(-pow((z.x + z.y * 0.5 + 0.010) * 130.0, 2.0))), 1.0 - smoothstep(-px, px, body));
    float bt = smoothstep(-0.005, 0.0, tab);
    col = over(col, vec3(0.0), (1.0 - smoothstep(0.0, 0.006, tab)) * 0.5);
    col = over(col, metal(0.0, 0.72 - (z.y - 0.07) * 4.0 - z.x * 14.0 - bt * 0.3 * sign(z.x + 0.004)), 1.0 - smoothstep(-px, px, tab));
    col = over(col, metal(0.0, 0.9 - z.x * 30.0), 1.0 - smoothstep(-px, px, loop1));
    col = over(col, behind(), smoothstep(0.90, 0.99, p));
    fragColor = col * qt_Opacity;
}
