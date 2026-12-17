import SwiftUI

/// Açılış perdesi (17 Aralık 2026, Batuhan): mor ekranda Ragi el sallar, üstünde
/// logodaki "MagicPaper" yazısı el yazısıyla yazılır; i'nin noktası olan yıldız
/// en son yaylanarak konar, alt yazı yükselir. Tanıtım sayfalarının dili: tek
/// doygun mor, beyaz ve sarı, `MP.M.pop`.
///
/// Sistemin lansman ekranı (`Info.plist` → `UILaunchScreen`: `Colors/actionPrimary`
/// + `LaunchRagi`) bu görünümün ilk karesiyle aynıdır: aynı mor, ekranın tam
/// ortasında aynı boyda Ragi. Uygulama açılınca Ragi yerinden kıpırdamadan
/// canlanır, yazı onun üstünde yazılmaya başlar.
///
/// Yazı vektördür (`WordmarkPaths`, logodan `Tools/make_wordmark_paths.py` ile):
/// harfler dolgu, kalem harflerin orta çizgisini izleyen kalın bir maske; ucunda
/// küçük bir parıltı yürür.
/// Reduce Motion: yazı ve alt yazı tek çapraz geçişle belirir; kalem yok.
struct LaunchSplashView: View {
    /// Ragi'nin genişliği (pt). `Tools/make_launch_ragi.py` ile aynı; değişirse ikisi birlikte.
    static let ragiWidth: CGFloat = 180
    /// `Brand/mascotWaving` yükseklik / genişlik (890 × 1024).
    static let ragiAspect: CGFloat = 1024.0 / 890.0
    /// Yazının yazılma süresi (sn).
    static let writing: Double = 1.3

    let reduceMotion: Bool

    @State private var written: CGFloat = 0
    @State private var dotted = false
    @State private var tagged = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let ragiH = Self.ragiWidth * Self.ragiAspect
            let logoW = min(size.width - MPSpacing.screenH * 2, 320)
            let logoH = logoW * WordmarkPaths.aspect
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            ZStack {
                MP.C.introPurple

                MascotImage(mascot: .waving, width: Self.ragiWidth, act: .wave)
                    .frame(width: Self.ragiWidth, height: ragiH)
                    .position(center)

                HandwrittenWordmark(progress: written, dotted: dotted, reduceMotion: reduceMotion)
                    .frame(width: logoW, height: logoH)
                    .position(x: center.x, y: center.y - ragiH / 2 - MPSpacing.xl - logoH / 2)

                Text("Her çocuğun kendi masal dünyası")
                    .mpText(.cardTitle)
                    .foregroundStyle(MP.C.introPaper.opacity(0.88))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, MPSpacing.screenH)
                    .frame(width: size.width)
                    .opacity(tagged ? 1 : 0)
                    .offset(y: tagged || reduceMotion ? 0 : 20)
                    .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop, value: tagged)
                    .position(x: center.x, y: center.y + ragiH / 2 + MPSpacing.xl)
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
        .task { await play() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "MagicPaper"))
        .allowsHitTesting(false)
    }

    private func play() async {
        // İlk kare lansman ekranıyla aynı kalsın: bir kare bekle, sonra yaz.
        await Task.yield()
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.25)) {
                written = 1
                dotted = true
                tagged = true
            }
            return
        }
        do { try await Task.sleep(for: .milliseconds(150)) } catch { return }
        withAnimation(.timingCurve(0.42, 0.05, 0.5, 0.97, duration: Self.writing)) { written = 1 }
        do { try await Task.sleep(for: .milliseconds(Int(Self.writing * 1000) - 120)) } catch { return }
        dotted = true
        do { try await Task.sleep(for: .milliseconds(140)) } catch { return }
        tagged = true
    }
}

/// Logodaki "MagicPaper": "Magic" beyaz, "Paper" sarı; i'nin noktası yıldız.
private struct HandwrittenWordmark: View {
    let progress: CGFloat
    let dotted: Bool
    let reduceMotion: Bool

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            ZStack(alignment: .topLeading) {
                ZStack {
                    WordmarkFill(polygons: WordmarkPaths.magic)
                        .fill(MP.C.introPaper, style: FillStyle(eoFill: true))
                    WordmarkFill(polygons: WordmarkPaths.paper)
                        .fill(MP.C.introStar, style: FillStyle(eoFill: true))
                }
                .mask {
                    if reduceMotion {
                        Rectangle().opacity(progress)
                    } else {
                        WordmarkStrokes()
                            .trim(from: 0, to: progress)
                            .stroke(style: StrokeStyle(lineWidth: WordmarkPaths.penWidth * w,
                                                       lineCap: .round, lineJoin: .round))
                    }
                }

                if !reduceMotion {
                    PenTip(progress: progress, size: WordmarkPaths.penWidth * w * 0.7)
                        .fill(MP.C.introStar)
                        .opacity(progress > 0 && progress < 1 ? 1 : 0)
                }

                IntroSparkle()
                    .fill(MP.C.introStar)
                    .frame(width: WordmarkPaths.dotSize * w * 1.15, height: WordmarkPaths.dotSize * w * 1.15)
                    .scaleEffect(dotted ? 1 : 0)
                    .rotationEffect(.degrees(dotted ? 0 : -90))
                    .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop, value: dotted)
                    .position(x: WordmarkPaths.dot.x * w, y: WordmarkPaths.dot.y * w)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Harflerin dış ve iç çizgileri; köşeler orta noktalardan geçen eğrilerle yumuşar.
private struct WordmarkFill: Shape {
    let polygons: [[CGPoint]]

    func path(in rect: CGRect) -> Path {
        let s = rect.width
        var path = Path()
        for poly in polygons where poly.count > 2 {
            let pts = poly.map { CGPoint(x: rect.minX + $0.x * s, y: rect.minY + $0.y * s) }
            path.move(to: Self.mid(pts[pts.count - 1], pts[0]))
            for i in 0..<pts.count {
                path.addQuadCurve(to: Self.mid(pts[i], pts[(i + 1) % pts.count]), control: pts[i])
            }
            path.closeSubpath()
        }
        return path
    }

    private static func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }
}

/// Kalemin yolu: harflerin orta çizgileri, yazılış sırasıyla.
private struct WordmarkStrokes: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width
        var path = Path()
        for stroke in WordmarkPaths.strokes where !stroke.isEmpty {
            path.addLines(stroke.map { CGPoint(x: rect.minX + $0.x * s, y: rect.minY + $0.y * s) })
        }
        return path
    }
}

/// Kalemin ucundaki parıltı: yazının vardığı yerde durur.
private struct PenTip: Shape {
    var progress: CGFloat
    let size: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard progress > 0 else { return Path() }
        let trail = WordmarkStrokes().path(in: rect).trimmedPath(from: 0, to: min(progress, 1))
        guard let tip = trail.currentPoint else { return Path() }
        return IntroSparkle().path(in: CGRect(x: tip.x - size / 2, y: tip.y - size / 2, width: size, height: size))
    }
}

/// Uygulamanın üstünde açılış perdesi: perde oynar, sonra hafifçe büyüyerek
/// çekilir ve altında hazır bekleyen ekran görünür. Her soğuk açılışta bir kez.
struct LaunchSplashCurtain: ViewModifier {
    /// Yazı biter, yıldız konar, alt yazı okunur; sonra perde çekilir.
    static let holdMilliseconds = Int(LaunchSplashView.writing * 1000) + 750

    let enabled: Bool
    @State private var visible: Bool
    @State private var leaving = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(enabled: Bool) {
        self.enabled = enabled
        _visible = State(initialValue: enabled)
    }

    func body(content: Content) -> some View {
        content.overlay {
            if visible {
                LaunchSplashView(reduceMotion: reduceMotion)
                    .scaleEffect(leaving && !reduceMotion ? 1.06 : 1)
                    .opacity(leaving ? 0 : 1)
                    .task { await hold() }
            }
        }
    }

    private func hold() async {
        do { try await Task.sleep(for: .milliseconds(reduceMotion ? 900 : Self.holdMilliseconds)) } catch { return }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : MP.M.slow) { leaving = true }
        do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
        visible = false
    }
}

extension View {
    /// Açılış perdesi (`LaunchSplashView`). İlk kurulumda tanıtım kendi açılışını
    /// aynı perdeyle oynar; orada `enabled` false verilir.
    func launchSplash(enabled: Bool) -> some View {
        modifier(LaunchSplashCurtain(enabled: enabled))
    }
}
