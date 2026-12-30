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
    float g = clamp(gap, 0.0, 1.0), live = smoothstep(0.0, 0.05, g);
    float mask = tap(uv).a, fr = floor(seed * 13.0);
    float bend = (noise(vec2(uv.y * 5.0, seed)) - 0.5) * 0.30 * g * g;
    float tear = step(0.80, noise(vec2(uv.y * 9.0 + fr, fr))) * (hash(fr) - 0.5) * 0.35 * g;
    float roll = fract(uv.y + g * g * 2.3);
    float bar = smoothstep(0.0, 0.05, roll) * smoothstep(1.0, 0.95, roll);
    vec2 at = vec2(uv.x + bend + tear, mix(uv.y, roll, step(0.02, g)));
    float ca = (0.012 * g + 0.02 * amount);
    vec4 c0 = tap(at), c1 = tap(at + vec2(ca, 0.0)), c2 = tap(at - vec2(ca * 1.6, 0.0));
    vec3 pic = vec3(c1.r, c0.g, c2.b);
    float ghost = tap(at - vec2(0.05, 0.0)).g * 0.35 * g;
    pic = mix(pic, vec3(dot(pic, vec3(0.3, 0.6, 0.1))), g * 0.85) + ghost;
    float streak = hash2(vec2(floor(px.x / 5.0 + hash(floor(px.y / 2.0) + fr) * 40.0), floor(px.y / 2.0) + fr * 3.0));
    float fine = hash2(floor(px / vec2(1.6, 1.4)) + fr * 7.0);
    float snow = fine * 0.55 + pow(streak, 5.0) * 0.75;
    float much = smoothstep(0.05, 0.85, g + (noise(vec2(uv.y * 7.0, seed * 2.0)) - 0.5) * 0.5 * live);
    vec3 rgb = mix(pic, vec3(0.86, 0.93, 1.0) * snow * 0.72, much);
    rgb *= mix(1.0, (0.35 + 0.65 * bar), live) * (1.0 - 0.20 * live * step(0.5, fract(px.y / 3.0)));
    vec2 v = uv - 0.5;
    rgb *= 1.0 - g * dot(v, v) * 0.9;
    fragColor = vec4(rgb * mask, mask) * qt_Opacity;
}
