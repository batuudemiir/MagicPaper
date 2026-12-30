import SwiftUI

/// Kapının işleyişi: `ParentGateState`'in kurallarını Face ID, saklanan şifre ve
/// anların saatiyle birleştirir.
@MainActor
final class ParentGateModel: ObservableObject {
    @Published private(set) var state: ParentGateState
    /// Bekleme sayacı için saniyede bir.
    @Published var now = Date()
    @Published private(set) var isWorking = false
    private(set) var digitAt = Date.distantPast
    private(set) var shakeAt = Date.distantPast
    private(set) var openedAt: Date?
    private(set) var liftedAt = Date.distantPast
    /// Kapı tuş takımından açıldı: yukarıda, olduğu yerde açılır.
    private(set) var openedFromKeys = false

    private let access = ParentAccess.shared
    private let asksOnly: Bool
    let kind: ParentBiometryKind
    let hasBiometry: Bool
    let isSignedIn: Bool
    let hasDeviceLock: Bool

    init(asksOnly: Bool, changesCode: Bool) {
        self.asksOnly = asksOnly
        state = asksOnly ? ParentGateState(asking: MPGateQuiz()) : access.gate(changesCode: changesCode)
        kind = access.biometry.kind
        hasBiometry = access.usesBiometry && access.biometry.kind != .none
        isSignedIn = AccountService.shared.account != nil
        hasDeviceLock = access.biometry.hasDeviceLock
    }

    var isWaiting: Bool { state.isWaiting(at: now) }

    func press(_ digit: Int) {
        now = Date()
        digitAt = now
        apply { $0.press(digit, code: access.codes.code, at: now) }
    }

    func deleteDigit() { state.deleteDigit() }

    func submitAnswer() {
        now = Date()
        apply { $0.submitAnswer(at: now) }
    }

    func forgot() { change { $0.forgot() } }
    func useCode() { change { $0.useCode() } }

    func retryBiometry() async {
        change { $0.useBiometry(at: Date()) }
        await runBiometry()
    }

    func runBiometry() async {
        guard state.step == .face, !isWorking else { return }
        isWorking = true
        let result = await access.biometry.authenticate()
        isWorking = false
        switch result {
        case .passed:
            apply { $0.biometryPassed() }
        case .missed:
            shakeAt = Date()
            change { $0.useCode(missed: true) }
            MPHaptics.tap()
        case .cancelled, .unavailable:
            change { $0.useCode() }
        }
    }

    /// Yüz, açılmadan önce bir kez denenir: tanımayan telefonda açık kalmasın.
    func answerOffer(_ accepted: Bool) async {
        guard state.step == .faceOffer, !isWorking else { return }
        if accepted {
            isWorking = true
            let result = await access.biometry.authenticate()
            isWorking = false
            guard result == .passed || result == .unavailable else { return }
            if result == .passed { access.setUsesBiometry(true) }
        }
        apply { $0.finishOffer() }
    }

    func recover() async {
        guard state.step == .forgot, !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        // Hesap yoksa çarpma sorusu yetmez: onu büyük bir çocuk da çözer.
        guard isSignedIn else {
            switch await access.biometry.confirmDeviceOwner() {
            case .passed: change { $0.recovered(verified: true) }
            case .unavailable: change { $0.recovered(verified: false) }
            case .missed, .cancelled: break
            }
            return
        }
        do {
            try await AccountService.shared.confirmOwner()
            change { $0.recovered(verified: true) }
        } catch AccountError.cancelled {
        } catch {
            change { $0.recoveryFailed() }
        }
    }

    private func change(_ edit: (inout ParentGateState) -> Void) {
        let lifted = state.step.usesKeypad
        edit(&state)
        if state.step == .open {
            openedFromKeys = lifted
        } else if state.step.usesKeypad != lifted { liftedAt = Date() }
    }

    private func apply(_ edit: (inout ParentGateState) -> ParentGateState.Effect) {
        var effect = ParentGateState.Effect.none
        change { effect = edit(&$0) }
        switch effect {
        case .none: return
        case .wrong:
            shakeAt = Date()
            MPHaptics.tap()
        case .saveCode(let code):
            access.codes.save(code)
        case .opened: break
        }
        if !asksOnly { access.lockout = state.lockout }
        if state.step == .open { openedAt = Date() }
    }
}

/// 28 · Kapı: tepenin yuvarlak kapısı. Face ID, tanımazsa dört rakamlı büyük
/// şifresi (karar: 23 Aralık 2026, Batuhan). Ebeveyn alanının kapısı olduğu
/// için Ragi ve arkadaşlar yok.
@MainActor
struct ParentDoorGate: View {
    /// Kapı açılınca ışığın içine girilir; öbür işlerde kapı açılır ve iş başlar.
    let entersRoom: Bool
    /// Kapı Profil'deki karttan açıldıysa kartın yeri: ekran oradan büyür, vazgeçince
    /// oraya döner. `nil` ise sistem nasıl açtıysa öyle.
    let card: CGRect?
    let onSuccess: () -> Void
    let onCancel: () -> Void

    @StateObject private var model: ParentGateModel
    @State private var shrink: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    private let asksOnly: Bool
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(entersRoom: Bool = false, card: CGRect? = nil, asksOnly: Bool = false, changesCode: Bool = false,
         onSuccess: @escaping () -> Void, onCancel: @escaping () -> Void) {
        self.entersRoom = entersRoom
        self.asksOnly = asksOnly
        self.card = card
        _shrink = State(initialValue: card == nil ? 0 : 1)
        self.onSuccess = onSuccess
        self.onCancel = onCancel
        _model = StateObject(wrappedValue: ParentGateModel(asksOnly: asksOnly, changesCode: changesCode))
    }

    private var still: Bool { reduceMotion || holdsStill }
    private var step: ParentGateStep { model.state.step }

    var body: some View {
        GeometryReader { geo in
            let full = CGSize(width: geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing,
                              height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom)
            let layout = DoorStageLayout(size: full)
            ZStack {
                TimelineView(.animation(minimumInterval: MP.M.RagiBeat.fluid, paused: still)) { timeline in
                    ParentDoorStage(scene: scene(at: timeline.date, wide: layout.isWide))
                }
                .modifier(ParentDoorShrink(amount: shrink, card: card ?? .zero))
                .ignoresSafeArea()

                controls(layout, geo.size)
                    .opacity(step == .open ? 0 : 1)
                    .modifier(ParentDoorControlsFade(amount: shrink))
                    .allowsHitTesting(step != .open && shrink == 0)
                    .animation(MP.M.easeOut, value: step == .open)
            }
        }
        .background { if card == nil { MP.C.Room.night.ignoresSafeArea() } }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .onAppear { if card != nil { withAnimation(MP.M.slow) { shrink = 0 } } }
        .onReceive(tick) { if model.isWaiting { model.now = $0 } }
        .task {
            guard step == .face else { return }
            // Kapı yerine otursun, sistem penceresi ondan sonra gelsin.
            try? await Task.sleep(for: .seconds(MP.M.doorLift))
            guard !Task.isCancelled else { return }
            await model.runBiometry()
        }
        .task(id: step == .open) { if step == .open { await open() } }
        .onChange(of: model.state.note) { _, _ in announce(noteText) }
        .onChange(of: step) { _, new in
            announce(new == .open ? "Kapı açıldı" : title)
        }
    }

    private func leave() {
        guard card != nil else { return onCancel() }
        withAnimation(MP.M.slow) { shrink = 1 } completion: { onCancel() }
    }

    // MARK: - Sahne

    private func scene(at date: Date, wide: Bool) -> DoorScene {
        var scene = DoorScene()
        if let openedAt = model.openedAt {
            scene.frame = still ? DoorMotion.openStill
                : DoorMotion.opening(at: date.timeIntervalSince(openedAt), entersRoom: entersRoom)
        }
        if !wide {
            let u = still ? 1 : MPCurve.easeInOut(MPCurve.part(date.timeIntervalSince(model.liftedAt), from: 0,
                                                               to: MP.M.doorLift))
            if step == .open {
                scene.lift = model.openedFromKeys ? 1 : 0
            } else {
                scene.lift = step.usesKeypad ? u : 1 - u
            }
        }
        if showsLights { scene.lights = (0..<ParentGateState.codeLength).map { light($0, at: date) } }
        if !still {
            scene.shake = DoorMotion.shake(at: date.timeIntervalSince(model.shakeAt))
            scene.time = date.timeIntervalSinceReferenceDate
        }
        return scene
    }

    private var showsLights: Bool {
        switch step {
        case .code, .create, .confirm: true
        case .open: model.openedFromKeys && !asksOnly
        case .face, .quiz, .faceOffer, .forgot: false
        }
    }

    private func light(_ index: Int, at date: Date) -> Double {
        let typed = model.state.typed.count
        if index < typed {
            guard index == typed - 1, !still else { return 1 }
            return min(1.3, MPCurve.jelly(date.timeIntervalSince(model.digitAt)))
        }
        guard !still, typed == 0, model.state.note != .none, index < model.state.lostLights else { return 0 }
        return 1 - MPCurve.part(date.timeIntervalSince(model.shakeAt), from: 0, to: MP.M.lanternLight * 3)
    }

    private func open() async {
        MPHaptics.success()
        MPSound.play(.twinkle)
        guard !still else {
            try? await Task.sleep(for: .seconds(MP.M.doorLift))
            if !Task.isCancelled { onSuccess() }
            return
        }
        try? await Task.sleep(for: .seconds(MP.M.DoorBeat.swing))
        MPSound.play(.lamp)
        let end = entersRoom ? MP.M.DoorBeat.total : MP.M.DoorBeat.opened
        try? await Task.sleep(for: .seconds(end - MP.M.DoorBeat.swing))
        if !Task.isCancelled { onSuccess() }
    }

    // MARK: - Yazılar ve tuşlar

    @ViewBuilder
    private func controls(_ layout: DoorStageLayout, _ size: CGSize) -> some View {
        if layout.isWide {
            HStack(spacing: 0) {
                VStack {
                    HStack { back; Spacer(minLength: 0) }
                    Spacer(minLength: 0)
                }
                .frame(width: size.width * 0.5)
                VStack(spacing: MPSpacing.sm) {
                    headline
                    if step == .quiz { question }
                    noteLine
                    footer(layout, keyHeight: MPSize.minTouchParent, keyWidth: 72)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.vertical, MPSpacing.sm)
        } else {
            VStack(spacing: MPSpacing.sm) {
                ZStack(alignment: .top) {
                    HStack { back; Spacer(minLength: 0); faceButton }
                    headline
                        .padding(.horizontal, MPSize.circleButton + MPSpacing.sm)
                        .padding(.top, MPSpacing.xs)
                }
                if step == .quiz { question }
                Spacer(minLength: 0)
                noteLine
                footer(layout, keyHeight: 42 * layout.unit, keyWidth: 56 * layout.unit)
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, MPSpacing.sm)
            .padding(.bottom, MPSpacing.lg)
        }
    }

    private var back: some View {
        MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", action: leave)
            .mpClearsWindowButtons(after: MPSpacing.screenH)
    }

    /// Tuş takımındayken Face ID'yi yeniden çağırır.
    @ViewBuilder
    private var faceButton: some View {
        if step == .code, model.hasBiometry {
            MPCircleButton(systemImage: model.kind.symbol, accessibilityLabel: "\(model.kind.name) ile aç") {
                Task { await model.retryBiometry() }
            }
            .disabled(model.isWaiting)
        }
    }

    private var headline: some View {
        VStack(spacing: MPSpacing.xxs) {
            Text(LocalizedStringKey(title))
                .mpText(.section)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(LocalizedStringKey(detail)).mpText(.supporting)
            }
        }
        .foregroundStyle(MP.C.Room.white)
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity)
    }

    private var question: some View {
        Text(model.state.typed.isEmpty ? model.state.quiz.question
             : model.state.quiz.question.replacingOccurrences(of: "?", with: model.state.typed))
            .font(.mpNumeral)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .foregroundStyle(MP.C.Room.light)
            .accessibilityLabel("\(model.state.quiz.a) çarpı \(model.state.quiz.b) kaç eder?")
            .accessibilityValue(model.state.typed)
            .accessibilityIdentifier("gateQuestion")
    }

    private var noteLine: some View {
        Text(LocalizedStringKey(noteText))
            .mpText(.supporting)
            .foregroundStyle(MP.C.Room.light)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .opacity(noteText.isEmpty ? 0 : 1)
    }

    @ViewBuilder
    private func footer(_ layout: DoorStageLayout, keyHeight: CGFloat, keyWidth: CGFloat) -> some View {
        switch step {
        case .open where !model.openedFromKeys:
            Color.clear.frame(height: keyHeight).accessibilityHidden(true)
        case .code, .quiz, .create, .confirm, .open:
            keypad(width: keyWidth, height: keyHeight, gap: layout.isWide ? MPSpacing.sm : 10 * layout.unit)
        case .face:
            choices {
                MPButton(title: "Şifreyle aç", kind: .onColor, fullWidth: true, chunky: true, action: { model.useCode() })
            }
        case .faceOffer:
            choices {
                MPButton(title: "\(model.kind.name) de açsın", systemImage: model.kind.symbol, kind: .onColor,
                         fullWidth: true, isLoading: model.isWorking, chunky: true) {
                    Task { await model.answerOffer(true) }
                }
                MPButton(title: "Yalnızca şifre", kind: .onArt) { Task { await model.answerOffer(false) } }
            }
        case .forgot:
            choices {
                MPButton(title: model.isSignedIn ? "Hesabına gir" : (model.hasDeviceLock ? "Telefonun kilidini aç" : "Soruya geç"), kind: .onColor,
                         fullWidth: true, isLoading: model.isWorking, chunky: true) {
                    Task { await model.recover() }
                }
                MPButton(title: "Şifreye dön", kind: .onArt, action: { model.useCode() })
            }
        }
    }

    private func choices<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: MPSpacing.md) { content() }
            .frame(maxWidth: MPSpacing.xxxl * 10)
            .padding(.bottom, MPSpacing.sm)
    }

    private func keypad(width: CGFloat, height: CGFloat, gap: CGFloat) -> some View {
        VStack(spacing: gap) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(1..<4, id: \.self) { column in digit(row * 3 + column, width, height) }
                }
            }
            HStack(spacing: gap) {
                Group {
                    switch step {
                    case .code: word("Unuttum", action: { model.forgot() })
                    case .quiz: word("Tamam", action: { model.submitAnswer() }).disabled(model.state.typed.isEmpty)
                    default: Color.clear.accessibilityHidden(true)
                    }
                }
                .frame(width: width, height: height)
                digit(0, width, height)
                // "Sil" her adımda aynı köşede.
                word("Sil", action: { model.deleteDigit() })
                    .frame(width: width, height: height)
            }
        }
        .opacity(model.isWaiting ? MP.M.pressDim : 1)
        .transition(.opacity)
    }

    private func digit(_ value: Int, _ width: CGFloat, _ height: CGFloat) -> some View {
        Button {
            MPHaptics.selection()
            model.press(value)
        } label: {
            Text(verbatim: "\(value)")
                .mpText(.page)
                .minimumScaleFactor(0.5)
                .foregroundStyle(MP.C.Room.ink)
                .frame(width: width, height: height)
                .background(MP.C.Room.white, in: RoundedRectangle(cornerRadius: MP.R.button, style: .continuous))
        }
        .buttonStyle(MPChunkyPressStyle(edge: MP.C.Room.edgeNight))
        .disabled(model.isWaiting)
        .accessibilityIdentifier("gateKey.\(value)")
        .accessibilityHint(showsLights ? "\(model.state.typed.count) rakam yazıldı" : "")
    }

    private func word(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(LocalizedStringKey(title))
                .mpText(.button)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(MP.C.Room.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
    }

    // MARK: - Metin

    private var title: String {
        switch step {
        case .face, .quiz, .open: "Bu bölüm büyükler için"
        case .code: "Büyük şifreni gir"
        case .create: "Büyük şifreni belirle"
        case .confirm: "Bir daha yaz"
        case .faceOffer: "\(model.kind.name) ile de açılsın mı?"
        case .forgot: "Şifreni mi unuttun?"
        }
    }

    private var detail: String? {
        switch step {
        case .face: "\(model.kind.name) seni tanıyınca kapı açılır."
        case .quiz: asksOnly ? "Devam etmek için işlemi çöz." : "Önce işlemi çöz, sonra şifreni belirle."
        case .create: "Çocuğunun bilmediği dört rakam seç."
        case .confirm: "Aynı dört rakam."
        case .faceOffer: "Şifren de açmaya devam eder."
        case .forgot:
            model.isSignedIn ? "Hesabına yeniden gir, sonra yeni bir şifre belirle."
                : (model.hasDeviceLock ? "Önce telefonun kilidini aç, sonra yeni bir şifre belirle."
                    : "Bir işlem çöz, sonra yeni bir şifre belirle.")
        case .code, .open: nil
        }
    }

    private var noteText: String {
        if model.isWaiting { return "Biraz bekleyelim: \(model.state.secondsLeft(at: model.now)) saniye." }
        switch model.state.note {
        case .none: return ""
        case .wrongCode: return "Bu şifre olmadı. Bir daha dene."
        case .wrongAnswer: return "Olmadı. Yeni soruyu dene."
        case .mismatch: return "İkisi aynı olmadı. Baştan seç."
        case .biometryMissed: return "\(model.kind == .touch ? "Parmak izi" : "Yüz") tanınmadı."
        case .signInFailed: return "Hesabına girilemedi. Bir daha deneyelim mi?"
        }
    }

    private func announce(_ text: String) {
        guard !text.isEmpty else { return }
        AccessibilityNotification.Announcement(String(localized: String.LocalizationValue(text))).post()
    }
}

#Preview("28 · Kapı") {
    ParentDoorGate(entersRoom: true, onSuccess: {}, onCancel: {})
}
