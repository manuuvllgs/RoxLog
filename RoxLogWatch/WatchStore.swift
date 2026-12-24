import Foundation
import Observation

/// Entrenos recibidos del iPhone. Se guardan para poder entrenar sin el móvil.
@MainActor @Observable
final class WatchStore {
    private(set) var workouts: [Workout] = JSONFile.load([Workout].self, from: "entrenos.json") ?? []
    private(set) var pendingSessions = 0

    func start() {
        Sync.shared.onWorkouts = { [weak self] workouts in
            self?.workouts = workouts
            JSONFile.save(workouts, to: "entrenos.json")
        }
        Sync.shared.onPendingChanged = { [weak self] count in
            self?.pendingSessions = count
        }
        Sync.shared.activate()
    }
}
