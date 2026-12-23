#include <metal_stdlib>
using namespace metal;

// Beş arkadaşın kuklası: baş ve kuyruk bölgesel döner, göz kendi çizgisine kapanır.
// `ragiBones`tan ayrı durur: arkadaşların kolu yok, göz kapağı boyanmaz, sıkışır.
static float2 friendBone(float2 p, float3 pivot, float3 area) {
    if (area.z <= 0.0) return p;
    float weight = 1.0 - smoothstep(area.z * 0.45, area.z, distance(p, area.xy));
    float angle = -pivot.z * weight;
    float2 d = p - pivot.xy;
    float s = sin(angle), c = cos(angle);
    return pivot.xy + float2(d.x * c - d.y * s, d.x * s + d.y * c);
}

// `open` 1 açık, 0'a yakın kapalı.
static float2 friendEye(float2 p, float4 eye, float open) {
    if (eye.z <= 0.0 || open >= 1.0) return p;
    float2 d = (p - eye.xy) / eye.zw;
    float weight = 1.0 - smoothstep(0.75, 1.25, length(d));
    float squeezed = eye.y + (p.y - eye.y) / max(open, 0.08);
    return float2(p.x, mix(p.y, clamp(squeezed, eye.y - eye.w * 1.25, eye.y + eye.w * 1.25), weight));
}

[[ stitchable ]] float2 friendBones(float2 position,
                                    float3 headPivot, float3 headArea,
                                    float3 tailPivot, float3 tailArea,
                                    float4 leftEye, float4 rightEye, float open) {
    float2 p = position;
    p = friendBone(p, tailPivot, tailArea);
    p = friendBone(p, headPivot, headArea);
    p = friendEye(p, leftEye, open);
    p = friendEye(p, rightEye, open);
    return p;
}
