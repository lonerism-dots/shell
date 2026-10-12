#version 440

// The surface: a strip along the top of the screen, and at each side of the
// screen a concave corner under the strip that keeps `gaps` away from the
// rounded corner of a window tiled there. In pixels of the item, from its
// top left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float stripHeight;
    // The window corner's radius and the exponent of its curve.
    float radius;
    float power;
    // Top, right, bottom, left.
    vec4 gaps;
    // Premultiplied.
    vec4 color;
};

// The width of the antialiased edge, as Hyprland's rounding.glsl.
const float SMOOTHING = 3.1415926535897932 / 5.34665792551;

// How far `offset`, measured from a window corner's center toward the corner,
// lies outside that corner's curve: the superellipse's implicit value over the
// length of its gradient, a distance to first order.
float cornerDistance(vec2 offset) {
    vec2 q = max(offset, vec2(1e-4));
    float norm = pow(pow(q.x, power) + pow(q.y, power), 1.0 / power);
    vec2 gradient = pow(q / norm, vec2(power - 1.0));
    return (norm - radius) / length(gradient);
}

// The cover of the concave corner around the window corner centered at
// `center`, for a point between that center and the screen's side.
float concaveCover(vec2 point, vec2 center, float gap) {
    if (point.y >= center.y)
        return 0.0;
    float distance = cornerDistance(abs(center - point));
    return smoothstep(0.0, 1.0, (distance - gap + SMOOTHING) / (SMOOTHING * 2.0));
}

void main() {
    vec2 point = qt_TexCoord0 * size;

    float cover = point.y < stripHeight ? 1.0 : 0.0;

    vec2 left = vec2(gaps.w + radius, stripHeight + gaps.x + radius);
    vec2 right = vec2(size.x - gaps.y - radius, stripHeight + gaps.x + radius);
    if (point.x < left.x)
        cover = max(cover, concaveCover(point, left, min(gaps.x, gaps.w)));
    if (point.x > right.x)
        cover = max(cover, concaveCover(point, right, min(gaps.x, gaps.y)));

    fragColor = color * cover * qt_Opacity;
}
