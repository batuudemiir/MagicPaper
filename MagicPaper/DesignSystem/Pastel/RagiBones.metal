#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Ragi'nin kuklası: tek parça çizimde baş, kuyruk, kollar ve kulaklar ayrı oynasın diye bölgesel
// döndürme. Her kemik: `pivot` (x, y) + açı (radyan), `area` merkez (x, y) + yarıçap.
// Değerler nokta cinsinden (`MPRagi.swift`, `RagiRig`). Bölge dışına doğru ağırlık
// yumuşakça söner, gövdeyle birleşim yeri kopmaz.
//
// Havadaki kol daire değil, kendi sınırıyla ayrılır: daire yanağın ucunu da içine alıyor,
// el sallanınca yanak uzuyordu (24 Aralık 2026, Batuhan).
static float2 turn(float2 p, float2 pivot, float angle) {
    float2 d = p - pivot;
    float s = sin(angle), c = cos(angle);
    return pivot + float2(d.x * c - d.y * s, d.x * s + d.y * c);
}

static float2 applyBone(float2 p, float3 pivot, float3 area) {
    float reach = distance(p, area.xy);
    float weight = 1.0 - smoothstep(area.z * 0.45, area.z, reach);
    return turn(p, pivot.xy, -pivot.z * weight);
}

/// Sınıra uzaklık: içeride artı, dışarıda eksi. `edge` x, y, x, y... dizisi.
static float inside(float2 p, device const float *edge, int count) {
    int n = count / 2;
    float nearest = 1e9;
    bool within = false;
    float2 b = float2(edge[2 * n - 2], edge[2 * n - 1]);
    for (int i = 0; i < n; i++) {
        float2 a = float2(edge[2 * i], edge[2 * i + 1]);
        if ((a.y > p.y) != (b.y > p.y) && p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
            within = !within;
        }
        float2 e = b - a;
        float u = clamp(dot(p - a, e) / max(dot(e, e), 1e-6), 0.0, 1.0);
        nearest = min(nearest, distance(p, a + u * e));
        b = a;
    }
    return within ? nearest : -nearest;
}

/// Omuzda sıfır, `reach.y` uzaklıkta tam dönüş. Dönüş uzaklığı bozmadığı için kol kopmaz.
static float limbWeight(float2 p, float3 pivot, float2 reach) {
    return smoothstep(reach.x, reach.y, distance(p, pivot.xy));
}

/// Yanağa değen kol: sınırın içi döner, dışı dar bir bantta yumuşakça durur.
static float2 applyLimb(float2 p, float3 pivot, float3 reach, device const float *edge, int count) {
    if (count < 6 || pivot.z == 0.0) { return p; }
    float weight = limbWeight(p, pivot, reach.xy);
    if (weight <= 0.0) { return p; }
    return turn(p, pivot.xy, -pivot.z * weight * smoothstep(-reach.z, 0.0, inside(p, edge, count)));
}

[[ stitchable ]] half4 ragiBones(float2 position, SwiftUI::Layer layer,
                                 float3 headPivot, float3 headArea,
                                 float3 tailPivot, float3 tailArea,
                                 float3 armPivot, float3 armArea,
                                 float3 earLeftPivot, float3 earLeftArea,
                                 float3 earRightPivot, float3 earRightArea,
                                 float3 limbPivot, float3 limbReach,
                                 device const float *limbEdge, int limbCount,
                                 float3 limbLeftPivot, float3 limbLeftReach,
                                 device const float *limbLeftEdge, int limbLeftCount) {
    // Bandı sıfır olan kolun çevresi boş: ayrı katman gibi döner, yanağın önünden geçer.
    bool loose = limbCount >= 6 && limbReach.z <= 0.0 && limbPivot.z != 0.0;

    float2 p = position;
    p = applyBone(p, tailPivot, tailArea);
    p = applyBone(p, armPivot, armArea);
    if (!loose) { p = applyLimb(p, limbPivot, limbReach, limbEdge, limbCount); }
    p = applyLimb(p, limbLeftPivot, limbLeftReach, limbLeftEdge, limbLeftCount);
    p = applyBone(p, headPivot, headArea);
    // Kulaklar başın çocuğu: önce baş çözülür, kulak kendi yerinde döner.
    p = applyBone(p, earLeftPivot, earLeftArea);
    p = applyBone(p, earRightPivot, earRightArea);
    half4 body = layer.sample(p);
    if (!loose) { return body; }

    float weight = limbWeight(position, limbPivot, limbReach.xy);
    if (weight <= 0.0) { return body; }
    // Kolun eski yeri boşalır, yeni yeri gövdenin üstüne çizilir. Kenar yarım noktada yumuşar.
    body *= 1.0h - half(saturate(inside(p, limbEdge, limbCount) * 2.0 + 0.5));
    float2 q = applyBone(turn(position, limbPivot.xy, -limbPivot.z * weight), headPivot, headArea);
    half4 limb = layer.sample(q) * half(saturate(inside(q, limbEdge, limbCount) * 2.0 + 0.5));
    return limb + body * (1.0h - limb.a);
}
