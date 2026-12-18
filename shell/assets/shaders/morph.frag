#version 440

// Up to twelve superellipse boxes drawn as one shape, flowing into each other
// over the narrower of their blend bands. Each box is stretched about its
// origin. In pixels of the item, from its top left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    // The exponent of the corner curve.
    float power;
    // Above 0, the radius limit forces a circular corner.
    float roundAtLimit;
    // Per box, by row: rect; inverted stretch; origin, radius and blend band;
    // color, premultiplied.
    mat4 shape0;
    mat4 shape1;
    mat4 shape2;
    mat4 shape3;
    mat4 shape4;
    mat4 shape5;
    mat4 shape6;
    mat4 shape7;
    mat4 shape8;
    mat4 shape9;
    mat4 shape10;
    mat4 shape11;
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
    float exponent = power;
    if (roundAtLimit > 0.0 && origin.z >= shorter) {
        exponent = 2.0;
    } else if (roundAtLimit <= 0.0 && origin.z > shorter && power > 2.0) {
        // Preserve the diagonal cut of the corner up to the circular limit.
        float depth = origin.z * (1.0 - pow(0.5, 1.0 / power));
        float maximumDepth = shorter * (1.0 - sqrt(0.5));
        exponent = depth >= maximumDepth ? 2.0 : clamp(-log(2.0) / log(1.0 - depth / shorter), 2.0, power);
    }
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
// quadratic smooth minimum, and the share of `b` in it; a hard union without a
// band.
vec2 blend(float a, float b, float band) {
    if (band <= 0.0)
        return a < b ? vec2(a, 0.0) : vec2(b, 1.0);
    float h = max(band - abs(a - b), 0.0) / band;
    float share = h * h * 0.5;
    float inset = share * band * 0.5;
    return a < b ? vec2(a - inset, share) : vec2(b - inset, 1.0 - share);
}

// Folds a box into the shapes that blend, `blended` with the widest band among
// them in `reach`, or into those that do not, `solid`; each with its color.
void add(inout float blended, inout vec4 blendedColor, inout float reach, inout float solid, inout vec4 solidColor, vec2 point, mat4 shape) {
    // A QML matrix arrives by column.
    mat4 rows = transpose(shape);
    vec4 origin = rows[2];
    float distance = boxDistance(point, rows[0], rows[1], origin);
    if (origin.w <= 0.0) {
        if (distance < solid) {
            solid = distance;
            solidColor = rows[3];
        }
        return;
    }
    vec2 joined = blend(blended, distance, min(origin.w, reach));
    blended = joined.x;
    blendedColor = mix(blendedColor, rows[3], joined.y);
    // Inside the box it covers the boxes before it, as a later item covers an
    // earlier one; the shares mix only where the boxes flow together.
    blendedColor = mix(blendedColor, rows[3], clamp(0.5 - distance, 0.0, 1.0));
    reach = max(reach, origin.w);
}

void main() {
    vec2 point = qt_TexCoord0 * size;

    float blended = 1e6;
    vec4 blendedColor = vec4(0.0);
    float reach = 0.0;
    float solid = 1e6;
    vec4 solidColor = vec4(0.0);
    add(blended, blendedColor, reach, solid, solidColor, point, shape0);
    add(blended, blendedColor, reach, solid, solidColor, point, shape1);
    add(blended, blendedColor, reach, solid, solidColor, point, shape2);
    add(blended, blendedColor, reach, solid, solidColor, point, shape3);
    add(blended, blendedColor, reach, solid, solidColor, point, shape4);
    add(blended, blendedColor, reach, solid, solidColor, point, shape5);
    add(blended, blendedColor, reach, solid, solidColor, point, shape6);
    add(blended, blendedColor, reach, solid, solidColor, point, shape7);
    add(blended, blendedColor, reach, solid, solidColor, point, shape8);
    add(blended, blendedColor, reach, solid, solidColor, point, shape9);
    add(blended, blendedColor, reach, solid, solidColor, point, shape10);
    add(blended, blendedColor, reach, solid, solidColor, point, shape11);
    float distance = min(blended, solid);
    // A blend or a stretch leaves the field no longer a distance in pixels, so
    // the edge is measured by how fast the field changes across a pixel.
    float pixel = max(length(vec2(dFdx(distance), dFdy(distance))), 1e-4);

    vec4 color = blended < solid ? blendedColor : solidColor;

    fragColor = color * clamp(0.5 - distance / pixel, 0.0, 1.0) * qt_Opacity;
}
