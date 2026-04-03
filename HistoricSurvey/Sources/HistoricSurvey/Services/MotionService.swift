import Foundation
import CoreMotion
import Combine

/// CMMotionManager wrapper that publishes real-time device attitude as
/// pitch, roll, and a boolean indicating whether the device is level
/// (within 1 degree tolerance on both axes).
///
/// Usage:
///     @StateObject private var motion = MotionService()
///     // call motion.startUpdates() in onAppear
///     // call motion.stopUpdates() in onDisappear
final class MotionService: ObservableObject {
    private let motionManager = CMMotionManager()
    private let updateQueue = OperationQueue()

    /// Device pitch in radians. Positive = tilted backward.
    @Published var pitch: Double = 0

    /// Device roll in radians. Positive = tilted right.
    @Published var roll: Double = 0

    /// True when both pitch and roll are within the level tolerance.
    @Published var isLevel: Bool = false

    /// Tolerance in radians. 1 degree ~ 0.01745 radians.
    private let levelToleranceRadians: Double = 1.0 * (.pi / 180.0)

    /// Update frequency: 10 Hz.
    private let updateInterval: TimeInterval = 1.0 / 10.0

    init() {
        updateQueue.name = "com.historicsurvey.motion"
        updateQueue.maxConcurrentOperationCount = 1
    }

    // MARK: - Lifecycle

    /// Begin receiving device motion updates at 10 Hz.
    func startUpdates() {
        guard motionManager.isDeviceMotionAvailable,
              !motionManager.isDeviceMotionActive else { return }

        motionManager.deviceMotionUpdateInterval = updateInterval
        motionManager.startDeviceMotionUpdates(to: updateQueue) { [weak self] motion, error in
            guard let self = self, let motion = motion, error == nil else { return }

            let newPitch = motion.attitude.pitch
            let newRoll = motion.attitude.roll
            let newIsLevel = abs(newPitch) < self.levelToleranceRadians
                          && abs(newRoll) < self.levelToleranceRadians

            DispatchQueue.main.async {
                self.pitch = newPitch
                self.roll = newRoll
                self.isLevel = newIsLevel
            }
        }
    }

    /// Stop receiving device motion updates.
    func stopUpdates() {
        guard motionManager.isDeviceMotionActive else { return }
        motionManager.stopDeviceMotionUpdates()
    }

    deinit {
        motionManager.stopDeviceMotionUpdates()
    }
}
