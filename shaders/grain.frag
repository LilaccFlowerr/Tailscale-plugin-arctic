#version 440
// Ordered-dither grain that fades up from the foot of a rounded box.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 ink;
    vec2 resolution;
    float radius;
    float reach;
    float wave;
    float time;
};

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

void main() {
    const float cell = 2.0;
    vec2 px = qt_TexCoord0 * resolution;
    vec2 id = floor(px / cell);
    vec2 p = id * cell + 0.5 * cell;
    float tide = 1.0 + wave * (0.35 * sin(p.x * 0.018 + time * 0.9) + 0.22 * sin(p.x * 0.047 - time * 1.4));
    float h = max(reach * resolution.y * tide, 0.001);
    float density = clamp(1.0 - (resolution.y - p.y) / h, 0.0, 1.0);
    vec2 q = abs(px - 0.5 * resolution) - 0.5 * resolution + radius;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float on = step(bayer4(id) + 0.03, density) * (1.0 - smoothstep(-0.5, 0.5, d));
    fragColor = ink * on * qt_Opacity;
}
