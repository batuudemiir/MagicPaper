import SwiftUI

/// "Kim okuyor?": profiller varken hiçbiri seçili değilse `MainContentView`
/// buraya düşer. Benim köşem'deki seçiciyle aynı dil: renkli harf madalyonu,
/// ad, yaş bandı ve masal sayısı.
struct ProfileSelectorView: View {
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @State private var showAddProfile = false
    /// Seçilen çocuk: yüzü zıplar, sonra ana sayfadaki yerine uçar.
    @State private var chosen: UUID?
    @State private var faces: [UUID: CGRect] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private func choose(_ profile: UserProfile) {
        guard chosen == nil else { return }
        let still = reduceMotion || voiceOver
        _ = MPStampTap.run(still: still, after: MP.M.FaceBeat.land, stamp: {
            withAnimation(MP.M.easeOut) { chosen = profile.id }
        }, action: {
            MPHaptics.selection()
            if !still, let face = faces[profile.id] { ProfileFlight.shared.start(profile, from: face) }
            profileManager.switchProfile(to: profile)
            chosen = nil
        })
    }

    var body: some View {
        VStack(spacing: 0) {
            MPTopBar(title: "Kim okuyor?") { EmptyView() }
                .padding(.horizontal, MPSpacing.screenH)

            ScrollView(showsIndicators: false) {
                VStack(spacing: MPSpacing.md) {
                    // Çocuğun açılışta gördüğü ilk ekran: Ragi karşılar (23 Ekim 2026).
                    MascotSays(mascot: .waving, text: "Merhaba! Bugün masalı kim dinleyecek?", mascotWidth: 72)
                        .padding(.bottom, MPSpacing.sm)
                    ForEach(profileManager.profiles) { profile in
                        Button { choose(profile) } label: {
                            HStack(spacing: MPSpacing.md) {
                                MPAvatar(name: profile.name, color: profile.mpColor, size: 52).accessibilityHidden(true)
                                    .mpGlobalFrame { faces[profile.id] = $0 }
                                    .mpPose(on: chosen == profile.id, seconds: MP.M.FaceBeat.total,
                                            anchor: .bottom, pose: MPMoment.leap(at:))
                                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                                    Text(profile.name).mpText(.section).foregroundStyle(MPColor.textPrimary)
                                    Text("\(profile.mpAgeRange.shortLabel) yaş · \(storyCount(profile)) masal")
                                        .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                                }
                                Spacer(minLength: 0)
                                MPChevron()
                            }
                            .padding(MPSpacing.lg)
                            .background(MPColor.backgroundSurface, in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
                            .mpShadow(.card)
                        }
                        .buttonStyle(MPPressStyle())
                        .opacity(chosen == nil || chosen == profile.id ? 1 : 0.4)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, MPSpacing.xl)
                .padding(.vertical, MPSpacing.lg)
            }

            MPButton(title: "Yeni profil ekle", systemImage: "plus", kind: .secondary, fullWidth: true) {
                showAddProfile = true
            }
            .padding(.horizontal, MPSpacing.xl)
            .padding(.vertical, MPSpacing.md)
        }
        .background(MPColor.backgroundKid.ignoresSafeArea())
        .fullScreenCover(isPresented: $showAddProfile) {
            ProfileCreationView(mode: .addAnother)
        }
    }

    private func storyCount(_ p: UserProfile) -> Int {
        storyManager.stories.filter { $0.isReadable && $0.belongs(to: p) }.count
    }
}
