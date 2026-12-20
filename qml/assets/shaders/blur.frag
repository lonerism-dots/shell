#version 440

// The source sharp, and blurred where the mask covers it, by `progress`. In
// pixels of the item, from its top left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    // x, y, width and height of the mask's texture.
    vec4 maskRect;
    float progress;
};

layout(binding = 1) uniform sampler2D sharpSource;
layout(binding = 2) uniform sampler2D softSource;
layout(binding = 3) uniform sampler2D maskSource;

void main() {
    vec2 maskPoint = (qt_TexCoord0 * size - maskRect.xy) / maskRect.zw;
    bool inMask = all(greaterThanEqual(maskPoint, vec2(0.0))) && all(lessThanEqual(maskPoint, vec2(1.0)));
    float cover = inMask ? texture(maskSource, maskPoint).a : 0.0;

    fragColor = mix(texture(sharpSource, qt_TexCoord0), texture(softSource, qt_TexCoord0), progress * cover) * qt_Opacity;
}
