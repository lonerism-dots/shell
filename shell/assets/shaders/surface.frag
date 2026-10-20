#version 440

// The surface: a band along each edge of the screen, `edges` thick, around an
// opening with four concave corners. Each corner is concentric with the window
// corner under it. In pixels of the item, from its top left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    // How far the surface reaches in from each edge: top, right, bottom,
    // left.
    vec4 edges;
    // The compositor's window corner.
    float radius;
    // The exponent of the corner curve.
    float power;
    // The gaps between the opening and the windows: top, right, bottom, left.
    vec4 gaps;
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
    vec2 low = vec2(edges.w, edges.x);
    vec2 high = size - vec2(edges.y, edges.z);

    float cover = 0.0;
    if (point.x < low.x || point.y < low.y || point.x > high.x || point.y > high.y) {
        cover = 1.0;
    } else {
        vec2 reach = vec2(point.x < size.x / 2.0 ? gaps.w : gaps.y, point.y < size.y / 2.0 ? gaps.x : gaps.z) + radius;
        vec2 center = vec2(point.x < size.x / 2.0 ? low.x + reach.x : high.x - reach.x,
                           point.y < size.y / 2.0 ? low.y + reach.y : high.y - reach.y);
        vec2 offset = abs(point - center);
        bool beyondX = point.x < size.x / 2.0 ? point.x < center.x : point.x > center.x;
        bool beyondY = point.y < size.y / 2.0 ? point.y < center.y : point.y > center.y;
        if (beyondX && beyondY)
            cover = concaveCover(offset, reach);
    }

    fragColor = color * cover * qt_Opacity;
}
