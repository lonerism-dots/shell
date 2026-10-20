#version 440

// A box with superellipse corners. In pixels of the item, from its top left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Premultiplied.
    vec4 color;
    float radius;
    // The exponent of the corner curve.
    float exponent;
    vec2 size;
};

void main() {
    vec2 halfSize = size / 2.0;
    float r = min(radius, min(halfSize.x, halfSize.y));
    // From the center of the nearest corner curve, positive outside it.
    vec2 q = abs(qt_TexCoord0 * size - halfSize) - (halfSize - vec2(r));

    float distance;
    if (q.x > 0.0 && q.y > 0.0 && r > 0.0) {
        // The curve's implicit value over the length of its gradient gives
        // the distance to first order.
        vec2 p = q / r;
        float norm = pow(pow(p.x, exponent) + pow(p.y, exponent), 1.0 / exponent);
        vec2 gradient = pow(p / norm, vec2(exponent - 1.0)) / r;
        distance = (norm - 1.0) / length(gradient);
    } else {
        distance = max(q.x, q.y) - r;
    }

    fragColor = color * clamp(0.5 - distance, 0.0, 1.0) * qt_Opacity;
}
