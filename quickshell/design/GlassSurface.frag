#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 surfaceSize;
    float cornerScale;
    vec4 tint;
    vec4 stroke;
    float strokeAlpha;
} ubuf;
layout(binding = 1) uniform sampler2D cornerMask;

void main() {
    vec2 edge = min(qt_TexCoord0, 1.0 - qt_TexCoord0) * ubuf.surfaceSize;
    vec2 uv = min(edge / (32.0 * max(ubuf.cornerScale, 0.0001)), vec2(0.99));
    vec4 mask = texture(cornerMask, uv);
    // Red is stroke coverage within the plate. Zero stroke alpha gives Linear Dodge.
    float alpha = ubuf.strokeAlpha * mask.r;
    fragColor = (ubuf.tint * (mask.a - alpha) + vec4(ubuf.stroke.rgb * mask.r, alpha)) * ubuf.qt_Opacity;
}
