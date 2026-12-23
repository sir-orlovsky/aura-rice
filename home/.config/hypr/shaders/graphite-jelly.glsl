#version 320 es
// @settle 0.5
precision highp float;
in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform vec2 surface_size;
uniform vec2 velocity;
uniform vec2 size_velocity;
uniform vec2 peak_velocity;
uniform vec2 peak_size_velocity;
uniform float time;
uniform float settle;
uniform float is_dragging;
uniform float is_floating;
void main() {
    vec2 motion = velocity + size_velocity * 0.55;
    vec2 peak = peak_velocity + peak_size_velocity * 0.55;
    bool tail = settle > 0.001;
    vec2 drive = tail ? peak : motion;
    float energy = clamp(length(drive) / 1800.0, 0.0, 1.0);
    float envelope = tail ? exp(-6.0 * settle) : 1.0;
    float amplitude = energy * envelope * 24.0;
    if (is_floating < 0.5 && is_dragging < 0.5) amplitude *= 0.45;
    vec2 direction = length(drive) > 0.1 ? normalize(drive) : vec2(1.0, 0.0);
    vec2 across = vec2(-direction.y, direction.x);
    vec2 rel = v_texcoord - 0.5;
    float phase = time * 31.0;
    float wave = sin(dot(rel, across) * 6.2831853 + phase);
    float ripple = sin(dot(rel, direction) * 6.2831853 - phase * 0.75);
    vec2 offset = (direction * wave + across * ripple * 0.35) * amplitude / max(surface_size, vec2(1.0));
    vec2 uv = v_texcoord - offset;
    if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
        fragColor = vec4(0.0);
    } else {
        fragColor = texture(tex, uv);
    }
}
