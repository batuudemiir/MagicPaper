import CoreMotion
import SwiftUI

@MainActor
@Observable
final class IntroTilt {
    private(set) var x: CGFloat = 0
    private let motion = CMMotionManager()

    func start() {
        guard !ProcessInfo.processInfo.isLowPowerModeEnabled,
              motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 30
        motion.startDeviceMotionUpdates(to: .main) { [weak self] value, _ in
            let roll = value?.attitude.roll ?? 0
            Task { @MainActor [weak self] in
                guard let self, motion.isDeviceMotionActive else { return }
                if ProcessInfo.processInfo.isLowPowerModeEnabled {
                    stop()
                } else {
                    let next = CGFloat(max(-10, min(10, roll * 15)))
                    if abs(next - x) >= 0.25 { x = next }
                }
            }
        }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        x = 0
    }
}
