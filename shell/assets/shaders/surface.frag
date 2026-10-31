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
    // Above 0, a band beside a bare edge has a corner too.
    float panelCorners;
};

// The width of the antialiased edge, as Hyprland's rounding.glsl.
const float SMOOTHING = 3.1415926535897932 / 5.34665792551;

// The distance from `offset` to the window's corner curve: a superellipse
// of `radius` with the exponent `power`, `offset` measured from its center
// toward the corner. Negative inside the window. The curve is sampled and the
// nearest sample refined, since a superellipse has no closed-form distance.
float cornerDistance(vec2 offset) {
    const int SAMPLES = 24;
    const float QUARTER = 1.5707963267948966;
    float exponent = 2.0 / power;
    float best = 1e9;
    float bestAngle = 0.0;
    for (int i = 0; i <= SAMPLES; i++) {
        float angle = QUARTER * float(i) / float(SAMPLES);
        vec2 onCurve = radius * vec2(pow(cos(angle), exponent), pow(sin(angle), exponent));
        float d = length(offset - onCurve);
        if (d < best) {
            best = d;
            bestAngle = angle;
        }
    }
    float step = QUARTER / float(SAMPLES);
    for (int i = 0; i < 6; i++) {
        step *= 0.5;
        float lower = clamp(bestAngle - step, 0.0, QUARTER);
        float upper = clamp(bestAngle + step, 0.0, QUARTER);
        vec2 atLower = radius * vec2(pow(cos(lower), exponent), pow(sin(lower), exponent));
        vec2 atUpper = radius * vec2(pow(cos(upper), exponent), pow(sin(upper), exponent));
        float dLower = length(offset - atLower);
        float dUpper = length(offset - atUpper);
        if (dLower < best) {
            best = dLower;
            bestAngle = lower;
        }
        if (dUpper < best) {
            best = dUpper;
            bestAngle = upper;
        }
    }
    vec2 q = max(offset / radius, vec2(0.0));
    bool inside = pow(q.x, power) + pow(q.y, power) < 1.0;
    return inside ? -best : best;
}

void main() {
    vec2 point = qt_TexCoord0 * size;
    vec2 low = vec2(edges.w, edges.x);
    vec2 high = size - vec2(edges.y, edges.z);

    float cover = 0.0;
    if (point.x < low.x || point.y < low.y || point.x > high.x || point.y > high.y) {
        cover = 1.0;
    } else {
        vec2 gap = vec2(point.x < size.x / 2.0 ? gaps.w : gaps.y, point.y < size.y / 2.0 ? gaps.x : gaps.z);
        vec2 reach = gap + radius;
        vec2 center = vec2(point.x < size.x / 2.0 ? low.x + reach.x : high.x - reach.x,
                           point.y < size.y / 2.0 ? low.y + reach.y : high.y - reach.y);
        vec2 offset = abs(point - center);
        bool beyondX = point.x < size.x / 2.0 ? point.x < center.x : point.x > center.x;
        bool beyondY = point.y < size.y / 2.0 ? point.y < center.y : point.y > center.y;
        // The opening's corner keeps the gap from the window's corner along
        // the whole curve. It exists between two edges with a band, and with
        // `panelCorners` where only one of them has one.
        float edgeX = point.x < size.x / 2.0 ? edges.w : edges.y;
        float edgeY = point.y < size.y / 2.0 ? edges.x : edges.z;
        bool cornered = panelCorners > 0.0 ? edgeX > 0.0 || edgeY > 0.0 : edgeX > 0.0 && edgeY > 0.0;
        if (cornered && beyondX && beyondY) {
            float distance = cornerDistance(offset) - min(gap.x, gap.y);
            cover = smoothstep(0.0, 1.0, (distance + SMOOTHING) / (SMOOTHING * 2.0));
        }
    }

    fragColor = color * cover * qt_Opacity;
}
