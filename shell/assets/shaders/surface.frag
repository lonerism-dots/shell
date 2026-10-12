#version 440

// The surface: a strip along the top of the screen, and at each side of the
// screen a concave corner under the strip. The corner reaches along the strip
// by `reach` and down only to the top gap, where no window ever reaches. In
// pixels of the item, from its top left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float stripHeight;
    // The exponent of the corner curve.
    float power;
    // The gap between the strip and the windows under it.
    float gap;
    // How far each corner reaches along the strip: left, right.
    vec2 reach;
    // Premultiplied.
    vec4 color;
};

// The width of the antialiased edge, as Hyprland's rounding.glsl.
const float SMOOTHING = 3.1415926535897932 / 5.34665792551;

// The cover of a concave corner whose curve, a superellipse with the
// half-axes `reach`, is centered at `offset` away from the point: its
// implicit value over the length of its gradient gives the distance to first
// order.
float concaveCover(vec2 offset, vec2 reach) {
    vec2 q = max(offset / reach, vec2(1e-4));
    float norm = pow(pow(q.x, power) + pow(q.y, power), 1.0 / power);
    vec2 gradient = pow(q / norm, vec2(power - 1.0)) / reach;
    float distance = (norm - 1.0) / length(gradient);
    return smoothstep(0.0, 1.0, (distance + SMOOTHING) / (SMOOTHING * 2.0));
}

void main() {
    vec2 point = qt_TexCoord0 * size;

    float cover = point.y < stripHeight ? 1.0 : 0.0;

    float bottom = stripHeight + gap;
    if (point.y >= stripHeight && point.y < bottom) {
        if (point.x < reach.x)
            cover = concaveCover(vec2(reach.x - point.x, bottom - point.y), vec2(reach.x, gap));
        else if (point.x > size.x - reach.y)
            cover = concaveCover(vec2(point.x - (size.x - reach.y), bottom - point.y), vec2(reach.y, gap));
    }

    fragColor = color * cover * qt_Opacity;
}
