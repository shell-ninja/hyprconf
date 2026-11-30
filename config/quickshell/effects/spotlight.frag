#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float w;
    float h;
    float radius;
    float borderWidth;
    float spotRadius;
    float strength;
    float innerWash;
    vec4 glowColor;
    vec4 mousePx;
};

float sdRoundedBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 size = vec2(max(2.0, w), max(2.0, h));
    vec2 px = qt_TexCoord0 * size;
    float r = clamp(radius, 0.0, min(size.x, size.y) * 0.5);
    float bw = max(1.0, borderWidth);

    float sdf = sdRoundedBox(px - size * 0.5, size * 0.5, r);

    // Crisp anti-aliased perimeter border + subtle optical glow halo right along the edge
    float edgeDist = abs(sdf + bw * 0.45) - bw * 0.48;
    float borderMask = 1.0 - smoothstep(0.0, 1.15, edgeDist);
    float edgeHalo = exp(-abs(sdf) * 0.55) * 0.24;

    // Subtle interior rim bloom near the illuminated border
    float insideMask = 1.0 - smoothstep(-0.5, 0.6, sdf);
    float rimFade = exp(max(sdf, -36.0) / 14.0) * insideMask;

    // Radial cursor spotlight falloff
    float cursorDist = length(px - mousePx.xy);
    float norm = clamp(1.0 - cursorDist / max(8.0, spotRadius), 0.0, 1.0);
    float radial = norm * norm * (3.0 - 2.0 * norm);
    float hotCore = pow(norm, 2.0) * 0.35;
    float spot = clamp(radial + hotCore, 0.0, 1.0);

    float alpha = strength * ((borderMask + edgeHalo) * spot + rimFade * radial * innerWash);
    alpha = clamp(alpha, 0.0, 1.0) * qt_Opacity;

    fragColor = vec4(glowColor.rgb * alpha, alpha);
}
