#version 440

// `revealed` over `source` inside a circle around the item's center, with a
// soft edge `edge` wide inside the circle. In pixels of the item, from its top
// left.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float radius;
    float edge;
};

layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D revealed;

void main() {
    float distance = length(qt_TexCoord0 * size - size / 2.0);
    float inside = 1.0 - smoothstep(radius - edge, radius, distance);

    fragColor = mix(texture(source, qt_TexCoord0), texture(revealed, qt_TexCoord0), inside) * qt_Opacity;
}
