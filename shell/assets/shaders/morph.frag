#version 440

// Up to five superellipse boxes drawn as one shape, flowing into each other
// over the narrower of their blend bands. Each box is stretched about its
// origin. In pixels of the item, from its top left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    // Premultiplied.
    vec4 color;
    // The exponent of the corner curve.
    float power;
    // Per box: x, y, width and height; the stretch matrix's xx, xy and yy,
    // inverted; the origin's x and y, the radius and the blend band's width.
    vec4 rect0;
    vec4 stretch0;
    vec4 origin0;
    vec4 rect1;
    vec4 stretch1;
    vec4 origin1;
    vec4 rect2;
    vec4 stretch2;
    vec4 origin2;
    vec4 rect3;
    vec4 stretch3;
    vec4 origin3;
    vec4 rect4;
    vec4 stretch4;
    vec4 origin4;
};

// Positive outside the box.
float boxDistance(vec2 point, vec4 rect, vec4 stretch, vec4 origin) {
    if (rect.z <= 0.0 || rect.w <= 0.0)
        return 1e6;

    vec2 offset = point - origin.xy;
    vec2 local = origin.xy + vec2(stretch.x * offset.x + stretch.y * offset.y,
                                  stretch.y * offset.x + stretch.z * offset.y);

    vec2 halfSize = rect.zw / 2.0;
    float shorter = min(halfSize.x, halfSize.y);
    float r = min(origin.z, shorter);
    // A corner rounded to half the shorter side is a half circle, as in Box.
    float exponent = origin.z >= shorter ? 2.0 : power;
    // From the center of the nearest corner curve.
    vec2 q = abs(local - rect.xy - halfSize) - (halfSize - vec2(r));

    if (q.x > 0.0 && q.y > 0.0 && r > 0.0) {
        // The curve's implicit value over the length of its gradient gives
        // the distance to first order.
        vec2 p = q / r;
        float norm = pow(pow(p.x, exponent) + pow(p.y, exponent), 1.0 / exponent);
        vec2 gradient = pow(p / norm, vec2(exponent - 1.0)) / r;
        return (norm - 1.0) / length(gradient);
    }
    return max(q.x, q.y) - r;
}

// A smooth union whose blend runs over a band `band` wide, as Inigo Quilez's
// quadratic smooth minimum; a hard union without a band.
float blend(float a, float b, float band) {
    if (band <= 0.0)
        return min(a, b);
    float h = max(band - abs(a - b), 0.0) / band;
    return min(a, b) - h * h * band * 0.25;
}

// Folds a box into the shapes that blend, `blended` with the widest band among
// them in `reach`, or into those that do not, `solid`.
void add(inout float blended, inout float reach, inout float solid, vec2 point, vec4 rect, vec4 stretch, vec4 origin) {
    float distance = boxDistance(point, rect, stretch, origin);
    if (origin.w <= 0.0) {
        solid = min(solid, distance);
        return;
    }
    blended = blend(blended, distance, min(origin.w, reach));
    reach = max(reach, origin.w);
}

void main() {
    vec2 point = qt_TexCoord0 * size;

    float blended = 1e6;
    float reach = 0.0;
    float solid = 1e6;
    add(blended, reach, solid, point, rect0, stretch0, origin0);
    add(blended, reach, solid, point, rect1, stretch1, origin1);
    add(blended, reach, solid, point, rect2, stretch2, origin2);
    add(blended, reach, solid, point, rect3, stretch3, origin3);
    add(blended, reach, solid, point, rect4, stretch4, origin4);
    float distance = min(blended, solid);
    // A blend or a stretch leaves the field no longer a distance in pixels, so
    // the edge is measured by how fast the field changes across a pixel.
    float pixel = max(length(vec2(dFdx(distance), dFdy(distance))), 1e-4);

    fragColor = color * clamp(0.5 - distance / pixel, 0.0, 1.0) * qt_Opacity;
}
