#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Ragi'nin kuklası: tek parça çizimde baş, kuyruk, kollar ve kulaklar ayrı oynasın diye bölgesel
// döndürme. Her kemik: `pivot` (x, y) + açı (radyan), `area` merkez (x, y) + yarıçap.
// Değerler nokta cinsinden (`MPRagi.swift`, `RagiRig`). Bölge dışına doğru ağırlık
// yumuşakça söner, gövdeyle birleşim yeri kopmaz.
//
// Havadaki kol daire değil, kendi sınırıyla ayrılır: daire yanağın ucunu da içine alıyor,
// el sallanınca yanak uzuyordu (24 Aralık 2026, Batuhan). Kol gövdeden kesilir, ayrı katman
// gibi döner; eski yeri ya boşalır ya da çevresindeki tüyle kapanır.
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

/// Sınırın en yakın noktası (x, y) ve ona uzaklık: içeride artı, dışarıda eksi.
/// `edge` x, y, x, y... dizisi.
static float3 border(float2 p, device const float *edge, int count) {
    int n = count / 2;
    float reach = 1e9;
    float2 nearest = p;
    bool within = false;
    float2 b = float2(edge[2 * n - 2], edge[2 * n - 1]);
    for (int i = 0; i < n; i++) {
        float2 a = float2(edge[2 * i], edge[2 * i + 1]);
        if ((a.y > p.y) != (b.y > p.y) && p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
            within = !within;
        }
        float2 e = b - a;
        float2 q = a + clamp(dot(p - a, e) / max(dot(e, e), 1e-6), 0.0, 1.0) * e;
        float d = distance(p, q);
        if (d < reach) { reach = d; nearest = q; }
        b = a;
    }
    return float3(nearest, within ? reach : -reach);
}

/// Omuzda sıfır, `reach.y` uzaklıkta tam dönüş. Dönüş uzaklığı bozmadığı için kol kopmaz.
static float limbWeight(float2 p, float3 pivot, float2 reach) {
    return smoothstep(reach.x, reach.y, distance(p, pivot.xy));
}

/// Kolun kalktığı yer. `p` çizimdeki nokta. Arkası boşsa (`cover` yok) silinir; yanağın
/// önündeki kolda sade sınırın (`cover`) hemen dışındaki tüy içeri aynalanır.
static half4 clearLimb(half4 body, float2 p, SwiftUI::Layer layer, float weight, float3 pivot, float3 reach,
                       device const float *edge, int count, device const float *cover, int coverCount) {
    if (count < 6 || pivot.z == 0.0 || weight <= 0.0) { return body; }
    float depth = border(p, edge, count).z;
    if (coverCount < 6) {
        // Patinin yumuşak kenarı sınırın biraz dışına taşar; silinmezse ince bir çizgi kalır.
        return body * (1.0h - half(saturate((depth + reach.z * 0.5) * 2.0 + 0.5)));
    }
    float share = smoothstep(-reach.z, 0.0, depth) * saturate(abs(pivot.z) * 100.0);
    if (share <= 0.0) { return body; }
    float3 rim = border(p, cover, coverCount);
    float2 away = (rim.xy - p) * (rim.z > 0.0 ? 1.0 : -1.0) / max(abs(rim.z), 1e-3);
    return mix(body, layer.sample(rim.xy + away * (rim.z + 2.0 * reach.z)), half(share));
}

/// Dönmüş kol, gövdenin üstüne. Kenar yarım noktada yumuşar.
static half4 drawLimb(half4 body, float2 position, SwiftUI::Layer layer, float weight, float3 pivot, float inset,
                      float3 headPivot, float3 headArea, device const float *edge, int count) {
    if (count < 6 || pivot.z == 0.0 || weight <= 0.0) { return body; }
    float2 q = applyBone(turn(position, pivot.xy, -pivot.z * weight), headPivot, headArea);
    half4 limb = layer.sample(q) * half(saturate((border(q, edge, count).z + inset) * 2.0 + 0.5));
    return limb + body * (1.0h - limb.a);
}

[[ stitchable ]] half4 ragiBones(float2 position, SwiftUI::Layer layer,
                                 float3 headPivot, float3 headArea,
                                 float3 tailPivot, float3 tailArea,
                                 float3 armPivot, float3 armArea,
                                 float3 earLeftPivot, float3 earLeftArea,
                                 float3 earRightPivot, float3 earRightArea,
                                 float3 limbPivot, float3 limbReach,
                                 device const float *limbEdge, int limbCount,
                                 device const float *limbCover, int limbCoverCount,
                                 float3 limbLeftPivot, float3 limbLeftReach,
                                 device const float *limbLeftEdge, int limbLeftCount,
                                 device const float *limbLeftCover, int limbLeftCoverCount) {
    float2 p = position;
    p = applyBone(p, tailPivot, tailArea);
    p = applyBone(p, armPivot, armArea);
    p = applyBone(p, headPivot, headArea);
    // Kulaklar başın çocuğu: önce baş çözülür, kulak kendi yerinde döner.
    p = applyBone(p, earLeftPivot, earLeftArea);
    p = applyBone(p, earRightPivot, earRightArea);
    half4 body = layer.sample(p);

    // Önce iki kolun eski yeri kapanır, sonra kollar üste çizilir.
    float right = limbWeight(position, limbPivot, limbReach.xy);
    float left = limbWeight(position, limbLeftPivot, limbLeftReach.xy);
    body = clearLimb(body, p, layer, right, limbPivot, limbReach, limbEdge, limbCount, limbCover, limbCoverCount);
    body = clearLimb(body, p, layer, left, limbLeftPivot, limbLeftReach, limbLeftEdge, limbLeftCount,
                     limbLeftCover, limbLeftCoverCount);
    body = drawLimb(body, position, layer, right, limbPivot, limbCoverCount < 6 ? 0.0 : limbReach.z * 0.5,
                    headPivot, headArea, limbEdge, limbCount);
    return drawLimb(body, position, layer, left, limbLeftPivot, limbLeftCoverCount < 6 ? 0.0 : limbLeftReach.z * 0.5,
                    headPivot, headArea, limbLeftEdge, limbLeftCount);
}
