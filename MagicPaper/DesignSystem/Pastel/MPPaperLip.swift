// MPPaperLip.swift
// Kitap sayfası kimliği (2 Aralık 2026, Batuhan onayı; tasarım
// `docs/superpowers/specs/2026-12-02-kitap-sayfasi-kimlik-design.md`).

import SwiftUI

/// Sayfanın beyaz kâğıdı boyalı sahnenin üstüne yuvarlak omuzlarla biner.
/// Tam genişlikte sahnenin (ana sayfa başlığı, `MPArtHero`) alt kenarında
/// durur; sahne beyaza degrade ile erimez. Süs: VoiceOver'dan gizli.
struct MPPaperLip: View {
    var radius: CGFloat = MPRadius.sheet
    var fill: Color = MPColor.backgroundSurface

    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: radius, topTrailingRadius: radius, style: .continuous)
            .fill(fill)
            .frame(maxWidth: .infinity)
            .frame(height: radius)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
