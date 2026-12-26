import SwiftUI

struct MagicPaperPageTurnContainer<Page: View>: View {
    let theme: MP.ReadTheme
    
    /// The index of the currently active page.
    let leafIndex: Int
    /// The total number of leaves.
    let leafCount: Int
    
    /// Returns the view for a given leaf index.
    let page: (Int) -> Page
    
    /// Çevrilen sayfa indi; varılan yaprakla.
    let onArrive: (Int) -> Void
    
    /// Called when the user taps on the center of the page.
    let onTap: () -> Void

    /// Bu yaprağa kıvrılarak geçilmez: önceki sayfayı kendisi devralır (masal sonu).
    var takesOverPage: (Int) -> Bool = { _ in false }
    /// Düğmeden, taştan ya da bayraktan istenen yaprak (25 Aralık 2026).
    var request: ReaderTurnRequest? = nil
    /// Sayfa kesin çevriliyor; inmesi beklenmeden söylenir ki arkadaş birlikte yola çıksın.
    var onHeading: (Int) -> Void = { _ in }
    /// Uyku masalı: kâğıt sesi yok.
    var quiet = false
    /// Sayfaya basılı tutuldu; yeri sayfanın koordinatında.
    var onHold: ((CGPoint) -> Void)? = nil
    
    @Environment(\.scenePhase) private var scenePhase
    @State private var state = MagicPaperPageTurnState()
    @State private var queuedTurn: MagicPaperPageTurnDirection?
    /// Komşu olmayan yaprağa gidiliyorsa o.
    @State private var jumpTarget: Int?
    @State private var touch = ReaderTouch()
    
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            
            ZStack {
                // Determine adjacent page index based on drag direction
                let adjacentIndex = getAdjacentIndex()
                
                MagicPaperPageTurnRenderer(
                    state: state,
                    progress: state.progress,
                    theme: theme,
                    currentPage: {
                        page(leafIndex)
                    },
                    adjacentPage: {
                        if let adjacentIndex = adjacentIndex {
                            page(adjacentIndex)
                        } else {
                            // If there is no adjacent page (e.g. dragging past bounds), just show background or current
                            Color.clear
                        }
                    }
                )
            }
            .onChange(of: leafIndex) { _, index in
                state.reset()
                jumpTarget = nil
                if let direction = queuedTurn {
                    queuedTurn = nil
                    let target = index + (direction == .forward ? 1 : -1)
                    if (0..<leafCount).contains(target) { onArrive(target) }
                }
            }
            .onChange(of: request) { _, request in
                if let request { go(to: request.leaf) }
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase != .active else { return }
                queuedTurn = nil
                jumpTarget = nil
                state.reset()
                // Yarıda kalan çevirmede arkadaş taşına döner.
                onHeading(leafIndex)
            }
            .onDisappear { queuedTurn = nil; state.reset() }
            .contentShape(Rectangle())
            .mpGesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { value in
                        handleDragChanged(value: value, width: width)
                    }
                    .onEnded { value in
                        handleDragEnded(value: value, width: width)
                    },
                // Kaydırma yarıda kesildi: sayfa kıvrık kalıp dokunuşu yutmaz.
                settled: { if state.phase == .dragging { layBack() } }
            )
            .onTapGesture(coordinateSpace: .local) { location in
                // Basılı tutup bırakmak dokunuş sayılmaz.
                guard !touch.held else { return }
                handleTap(location: location, width: width)
            }
            .modifier(ReaderHold(touch: touch, onHold: onHold.map { hold in
                { point in if state.phase == .idle { hold(point) } }
            }))
        }
    }
    
    private func getAdjacentIndex() -> Int? {
        guard let direction = state.direction else { return nil }
        if let jumpTarget { return jumpTarget }
        
        if direction == .forward {
            return leafIndex + 1 < leafCount ? leafIndex + 1 : nil
        } else {
            return leafIndex - 1 >= 0 ? leafIndex - 1 : nil
        }
    }
    
    private func handleDragChanged(value: DragGesture.Value, width: CGFloat) {
        guard state.phase == .idle || state.phase == .dragging, !touch.held else { return }
        
        // Determine direction on first move if idle
        if state.phase == .idle {
            guard MagicPaperPageTurnGesture.isHorizontalDrag(translation: value.translation) else { return }
            
            let isForward = value.translation.width < 0
            if isForward && leafIndex >= leafCount - 1 { return } // Can't go forward from last
            if !isForward && leafIndex <= 0 { return } // Can't go backward from first
            if isForward && takesOverPage(leafIndex + 1) {
                handOver()
                return
            }
            
            state.direction = isForward ? .forward : .backward
            state.phase = .dragging
        }
        
        guard let direction = state.direction else { return }
        
        let rawProgress = MagicPaperPageTurnGesture.progress(translation: value.translation.width, totalWidth: width, direction: direction)
        
        // Prevent reverse dragging (progress < 0) from going visually backwards
        state.progress = max(0, rawProgress)
        
        // Haptic threshold check
        if state.progress >= MagicPaperPageTurnConfiguration.completionThreshold && !state.hapticTriggered {
            state.hapticTriggered = true
            if quiet { MPHaptics.tap() } else { MPHaptics.pageTurn() }
        }
    }
    
    private func handleDragEnded(value: DragGesture.Value, width: CGFloat) {
        if state.phase == .completing {
            guard MagicPaperPageTurnGesture.isHorizontalDrag(translation: value.translation) else { return }
            let direction: MagicPaperPageTurnDirection = value.translation.width < 0 ? .forward : .backward
            let progress = MagicPaperPageTurnGesture.progress(translation: value.translation.width,
                                                              totalWidth: width, direction: direction)
            if MagicPaperPageTurnGesture.shouldComplete(progress: progress, velocity: value.velocity.width, direction: direction) {
                queuedTurn = direction
            }
            return
        }
        if state.phase == .idle { handleDragChanged(value: value, width: width) }
        guard state.phase == .dragging, let direction = state.direction else { return }
        
        let velocity = value.velocity.width
        let shouldComplete = MagicPaperPageTurnGesture.shouldComplete(progress: state.progress, velocity: velocity, direction: direction)
        
        if shouldComplete {
            let interaction = state.interactionID
            state.phase = .completing
            let target = leafIndex + (direction == .forward ? 1 : -1)
            onHeading(target)
            withAnimation(MP.M.pageFinish(from: Double(state.progress)), completionCriteria: .logicallyComplete) {
                state.progress = 1
            } completion: {
                guard state.interactionID == interaction, state.phase == .completing else { return }
                state.reset()
                onArrive(target)
            }
        } else {
            layBack()
        }
    }

    /// Yarım bırakılan sayfa yerine yatar.
    private func layBack() {
        let interaction = state.interactionID
        state.phase = .cancelling
        withAnimation(MP.M.easeOut, completionCriteria: .removed) {
            state.progress = 0
        } completion: {
            if state.interactionID == interaction, state.phase == .cancelling { state.reset() }
        }
    }
    
    /// Kenara dokununca sayfa parmaksız da çevrilir: aynı kıvrım, `MP.M.page`.
    private func turn(_ direction: MagicPaperPageTurnDirection) {
        let target = leafIndex + (direction == .forward ? 1 : -1)
        if state.phase == .completing {
            // Hızlı dokunuş kaybolmaz: bu sayfa inince sıradaki geçer.
            queuedTurn = direction
            return
        }
        guard state.phase == .idle, (0..<leafCount).contains(target) else { return }
        if direction == .forward && takesOverPage(target) {
            handOver()
            return
        }
        curl(to: target)
    }

    /// İstenen yaprağa git: komşuya da uzağa da aynı kıvrımla.
    private func go(to target: Int) {
        guard (0..<leafCount).contains(target), target != leafIndex else { return }
        if abs(target - leafIndex) == 1 {
            if state.phase == .cancelling { state.reset() }
            turn(target > leafIndex ? .forward : .backward)
        } else if state.phase == .idle, !takesOverPage(target) {
            jumpTarget = target
            curl(to: target)
        } else {
            // Yolda bir sayfa varken uzağa gidilirse beklemeden varılır.
            queuedTurn = nil
            onArrive(target)
        }
    }

    private func curl(to target: Int) {
        state.direction = target > leafIndex ? .forward : .backward
        state.phase = .completing
        onHeading(target)
        let interaction = state.interactionID
        withAnimation(MP.M.page, completionCriteria: .logicallyComplete) {
            state.progress = 1
        } completion: {
            guard state.interactionID == interaction, state.phase == .completing else { return }
            state.reset()
            onArrive(target)
        }
    }

    /// Sıradaki yaprak bu sayfayı aynen gösterip kendisi kaldırır; kıvrım oynamaz.
    private func handOver() {
        // Yaprak değişene kadar ikinci çevirme başlamasın; `leafIndex` değişince sıfırlanır.
        state.direction = nil
        state.phase = .completing
        onArrive(leafIndex + 1)
    }

    private func handleTap(location: CGPoint, width: CGFloat) {
        guard state.phase == .idle || state.phase == .completing else { return }
        let edgeTapWidth = width * MagicPaperPageTurnConfiguration.edgeTapWidthRatio
        
        if location.x < edgeTapWidth {
            // Left edge tap -> previous page
            turn(.backward)
        } else if location.x > width - edgeTapWidth {
            // Right edge tap -> next page
            turn(.forward)
        } else {
            // Center tap
            onTap()
        }
    }
}

/// Parmağın sayfaya değdiği yer ve basılı tutulup tutulmadığı. Çizimi tetiklemez.
final class ReaderTouch {
    var start: CGPoint?
    var held = false
}

/// Sayfaya basılı tutma. Yeri `LongPressGesture` söylemez; ilk değen nokta
/// yanındaki sıfır mesafeli sürüklemeden okunur.
struct ReaderHold: ViewModifier {
    let touch: ReaderTouch
    let onHold: ((CGPoint) -> Void)?

    func body(content: Content) -> some View {
        content
            .simultaneousGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        guard touch.start != value.startLocation else { return }
                        touch.start = value.startLocation
                        touch.held = false
                    }
                    .onEnded { _ in touch.start = nil },
                including: onHold == nil ? .subviews : .all
            )
            .simultaneousGesture(
                LongPressGesture(minimumDuration: MP.M.ReaderBeat.hold, maximumDistance: 10)
                    .onEnded { _ in
                        guard let start = touch.start else { return }
                        touch.held = true
                        onHold?(start)
                    },
                including: onHold == nil ? .subviews : .all
            )
    }
}
