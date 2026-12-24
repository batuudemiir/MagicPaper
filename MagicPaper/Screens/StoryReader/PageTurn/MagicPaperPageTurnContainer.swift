import SwiftUI

struct MagicPaperPageTurnContainer<Page: View>: View {
    let theme: MP.ReadTheme
    
    /// The index of the currently active page.
    let leafIndex: Int
    /// The total number of leaves.
    let leafCount: Int
    
    /// Returns the view for a given leaf index.
    let page: (Int) -> Page
    
    /// Called when the user has explicitly completed a page turn gesture.
    let onTurnCompleted: (MagicPaperPageTurnDirection) -> Void
    
    /// Called when the user taps on the center of the page.
    let onTap: () -> Void

    /// Bu yaprağa kıvrılarak geçilmez: önceki sayfayı kendisi devralır (masal sonu).
    var takesOverPage: (Int) -> Bool = { _ in false }
    
    @Environment(\.scenePhase) private var scenePhase
    @State private var state = MagicPaperPageTurnState()
    @State private var queuedTurn: MagicPaperPageTurnDirection?
    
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
                if let direction = queuedTurn {
                    queuedTurn = nil
                    let target = index + (direction == .forward ? 1 : -1)
                    if (0..<leafCount).contains(target) { onTurnCompleted(direction) }
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { queuedTurn = nil; state.reset() }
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
                handleTap(location: location, width: width)
            }
        }
    }
    
    private func getAdjacentIndex() -> Int? {
        guard let direction = state.direction else { return nil }
        
        if direction == .forward {
            return leafIndex + 1 < leafCount ? leafIndex + 1 : nil
        } else {
            return leafIndex - 1 >= 0 ? leafIndex - 1 : nil
        }
    }
    
    private func handleDragChanged(value: DragGesture.Value, width: CGFloat) {
        guard state.phase == .idle || state.phase == .dragging else { return }
        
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
            MPHaptics.pageTurn()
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
            withAnimation(MP.M.pageFinish(from: Double(state.progress)), completionCriteria: .logicallyComplete) {
                state.progress = 1
            } completion: {
                guard state.interactionID == interaction, state.phase == .completing else { return }
                state.reset()
                onTurnCompleted(direction)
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
        state.direction = direction
        state.phase = .completing
        let interaction = state.interactionID
        withAnimation(MP.M.page, completionCriteria: .logicallyComplete) {
            state.progress = 1
        } completion: {
            guard state.interactionID == interaction, state.phase == .completing else { return }
            state.reset()
            onTurnCompleted(direction)
        }
    }

    /// Sıradaki yaprak bu sayfayı aynen gösterip kendisi kaldırır; kıvrım oynamaz.
    private func handOver() {
        // Yaprak değişene kadar ikinci çevirme başlamasın; `leafIndex` değişince sıfırlanır.
        state.direction = nil
        state.phase = .completing
        onTurnCompleted(.forward)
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
