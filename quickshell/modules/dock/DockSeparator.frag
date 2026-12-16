#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float lineHeight;
    vec4 stroke;
    float strokeAlpha;
} ubuf;

void main() {
    vec2 p = abs(qt_TexCoord0 - 0.5) * vec2(1.0, ubuf.lineHeight);
    float distance = length(vec2(p.x, max(0.0, p.y - 0.5 * ubuf.lineHeight + 0.5))) - 0.5;
    float coverage = clamp(0.5 - distance / max(fwidth(distance), 0.001), 0.0, 1.0);
    fragColor = vec4(ubuf.stroke.rgb, ubuf.strokeAlpha) * (ubuf.qt_Opacity * coverage);
}
