#version 440
// Burns the picture "source" away: several holes open, grow with ragged edges and leave what lies below.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float aspect; float seed; };
layout(binding = 1) uniform sampler2D source;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0., a = .5; for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + 17.; a *= .5; } return v; }

void main() {
    vec2 p = vec2(qt_TexCoord0.x * aspect, qt_TexCoord0.y);
    // when does the hole reach this point? (0 = at once)
    float when = 9.;
    for (int i = 0; i < 9; i++) {
        float n = float(i);
        vec2 c = vec2((mod(n, 3.) + .15 + .7 * hash(vec2(n, seed))) / 3. * aspect, (floor(n / 3.) + .15 + .7 * hash(vec2(seed, n + 7.))) / 3.);
        when = min(when, .34 * hash(vec2(n + 3., seed * 1.7)) + distance(p, c) * 1.35);
    }
    when += (fbm(p * 5.5 + seed) - .5) * .42 + (fbm(p * 26. - seed) - .5) * .09;
    float d = t * 1.28 - .16 - when;                       // above 0: burnt away
    vec2 shimmer = (vec2(noise(p * 30. + t * 9.), noise(p * 30. - t * 9.)) - .5) * .02 * smoothstep(-.12, 0., d);
    vec3 paper = texture(source, qt_TexCoord0 + shimmer).rgb;
    float left = 1. - smoothstep(-.007, .007, d);
    fragColor = vec4(paper * left, left) * qt_Opacity;
}
