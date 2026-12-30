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

vec2 fang(float x, float s) {
    float n = floor(itemSize.x / 25.0), id = floor(x * n + s), f = fract(x * n + s) * 2.0 - 1.0;
    float c = abs((id + 0.5 - s) / n - 0.5) * itemSize.x;
    float big = 0.55 + 0.2 * hash(id + s * 9.0) + 0.45 * (1.0 - smoothstep(14.0, 22.0, abs(c - 52.0)));
    return vec2(big * (1.0 - pow(abs(f), 1.4)), f);
}
vec4 row(vec4 col, float x, float y, float edge, float s, float show) {
    vec2 t = fang(x, s);
    float len = t.x * 24.0 * show, down = clamp((y - edge) / max(len, 0.01), 0.0, 1.0);
    vec3 bone = mix(vec3(0.66, 0.60, 0.53), vec3(0.98, 0.96, 0.91), smoothstep(0.0, 0.6, down));
    bone *= 1.0 - 0.5 * smoothstep(0.1, 1.0, abs(t.y + 0.2));
    bone += 0.18 * exp(-pow((t.y + 0.3) * 5.0, 2.0));
    float a = (1.0 - smoothstep(-0.7, 0.7, y - edge - len)) * smoothstep(-0.5, 0.5, y - edge) * step(0.02, show);
    return over(col, bone, a);
}
void main() {
    vec2 uv = qt_TexCoord0;
    float d = clamp(gap, 0.0, 1.0) * 0.62, show = smoothstep(0.0, 0.10, gap);
    float y = uv.y * itemSize.y, H = itemSize.y;
    float mid = 0.5 * H, move = d * H;
    float ca = (2.0 + 9.0 * amount) * amount / max(itemSize.x, 1.0);
    vec4 col = vec4(0.0);
    vec2 a = uv + vec2(0.0, d), c = uv - vec2(0.0, d);
    vec2 src = a.y < 0.5 ? a : c;
    if (a.y < 0.5 || c.y >= 0.5) { vec4 g = tap(src); col = vec4(tap(src + vec2(ca, 0.0)).r, g.g, tap(src - vec2(ca, 0.0)).b, g.a); }
    float body = step(6.0, uv.x * itemSize.x) * step(uv.x * itemSize.x, itemSize.x - 6.0);
    float lip = min(abs(y - (mid - move)), abs(y - (mid + move)));
    col.rgb = mix(col.rgb, edgeColor.rgb * col.a, exp(-lip / 2.2) * show * 0.7);
    col = row(col, uv.x, H - y, mid - move, 0.5, show * body);
    col = row(col, uv.x, y, mid - move, 0.0, show * body);
    float hit = clamp(amount, 0.0, 1.0);
    col.rgb += edgeColor.rgb * exp(-abs(y - mid) / 3.0) * hit * 0.7 * col.a;
    fragColor = col * qt_Opacity;
}
