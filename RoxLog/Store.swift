import Foundation
import Observation

@MainActor @Observable
final class Store {
    private(set) var workouts: [Workout] = JSONFile.load([Workout].self, from: "entrenos.json") ?? []
    private(set) var sessions: [SessionResult] = JSONFile.load([SessionResult].self, from: "sesiones.json") ?? []
    var settings: AppSettings = JSONFile.load(AppSettings.self, from: "ajustes.json") ?? AppSettings() {
        didSet { JSONFile.save(settings, to: "ajustes.json") }
    }

    func start() {
        addExampleOnce()
        Sync.shared.onActivated = { [weak self] in self?.push() }
        Sync.shared.onSession = { [weak self] in self?.receive($0) }
        Sync.shared.activate()
    }

    func save(_ workout: Workout) {
        if let i = workouts.firstIndex(where: { $0.id == workout.id }) {
            workouts[i] = workout
        } else {
            workouts.insert(workout, at: 0)
        }
        workoutsChanged()
    }

    func deleteWorkouts(at offsets: IndexSet) {
        for i in offsets.sorted(by: >) { workouts.remove(at: i) }
        workoutsChanged()
    }

    func update(_ session: SessionResult) {
        guard let i = sessions.firstIndex(where: { $0.id == session.id }) else { return }
        sessions[i] = session
        JSONFile.save(sessions, to: "sesiones.json")
    }

    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
        JSONFile.save(sessions, to: "sesiones.json")
    }

    /// La primera vez que se abre la app, para que el historial no esté vacío. Si se borra, no vuelve.
    private func addExampleOnce() {
        let key = "ejemploAnadido"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        // Ayer a las 19:05.
        let calendar = Calendar.current
        let yesterday = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let start = calendar.date(bySettingHour: 19, minute: 5, second: 0, of: yesterday) ?? yesterday
        guard let example = ExampleSession.make(start: start) else { return }
        UserDefaults.standard.set(true, forKey: key)
        receive(example)
    }

    private func receive(_ session: SessionResult) {
        // El reloj puede reenviar una sesión; no hay que pisar lo corregido aquí.
        guard !sessions.contains(where: { $0.id == session.id }) else { return }
        sessions.append(session)
        sessions.sort { $0.start > $1.start }
        JSONFile.save(sessions, to: "sesiones.json")
    }

    private func workoutsChanged() {
        JSONFile.save(workouts, to: "entrenos.json")
        push()
    }

    private func push() { Sync.shared.send(workouts: workouts) }
}
