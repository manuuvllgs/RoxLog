import Foundation
import HealthKit
import Observation
import WatchKit

/// Une la lógica de estaciones con la sesión de entreno de HealthKit.
@MainActor @Observable
final class WorkoutManager: NSObject {
    enum State {
        case idle, active, saving
        case done(SessionResult)
    }

    private(set) var state: State = .idle
    private(set) var engine: SessionEngine?
    private(set) var heartRate: Double?
    private(set) var kilocalories: Double?
    private(set) var averageHeartRate: Double?
    private(set) var maxHeartRate: Double?
    /// Metros medidos en la carrera en curso; nil si aún no hay medida o no se está corriendo.
    private(set) var runMeters: Double?
    /// Aviso si Salud no está disponible. Los tiempos se registran igualmente.
    private(set) var healthMessage: String?

    @ObservationIgnored private let store = HKHealthStore()
    @ObservationIgnored private var session: HKWorkoutSession?
    @ObservationIgnored private var builder: HKLiveWorkoutBuilder?
    @ObservationIgnored private var samples: [HeartSample] = []
    @ObservationIgnored private var distance: DistanceTrack?
    @ObservationIgnored private var isFinalizing = false
    @ObservationIgnored private var lastHardwarePress = Date.distantPast
    @ObservationIgnored private var alerts: Task<Void, Never>?

    func requestAuthorization() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let share: Set<HKSampleType> = [HKQuantityType.workoutType()]
        let read: Set<HKObjectType> = [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned),
                                       HKQuantityType(.distanceWalkingRunning)]
        try? await store.requestAuthorization(toShare: share, read: read)
    }

    // MARK: Control del entreno

    func start(_ workout: Workout) async {
        guard engine == nil else { return }
        await requestAuthorization()
        let now = Date()
        guard engine == nil, let engine = SessionEngine(workout: workout, start: now) else { return }

        samples = []
        heartRate = nil
        averageHeartRate = nil
        maxHeartRate = nil
        kilocalories = nil
        distance = DistanceTrack(start: now)
        runMeters = nil
        healthMessage = nil
        isFinalizing = false
        self.engine = engine
        state = .active
        WKInterfaceDevice.current().play(.start)
        scheduleAlerts()

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .other
        configuration.locationType = .unknown
        do {
            let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
            let builder = session.associatedWorkoutBuilder()
            let source = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
            // Con el tipo "Otro", la distancia no se recoge si no se pide.
            source.enableCollection(for: HKQuantityType(.distanceWalkingRunning), predicate: nil)
            builder.dataSource = source
            session.delegate = self
            builder.delegate = self
            self.session = session
            self.builder = builder
            session.startActivity(with: now)
            try await builder.beginCollection(at: now)
        } catch {
            healthMessage = "Sin acceso a Salud: solo se guardarán los tiempos."
        }
    }

    func markDone() {
        engine?.markDone(at: Date())
        WKInterfaceDevice.current().play(.success)
        engineChanged()
    }

    func startNext() {
        engine?.startNext(at: Date())
        WKInterfaceDevice.current().play(.start)
        engineChanged()
    }

    func undo() {
        engine?.undo(at: Date())
        WKInterfaceDevice.current().play(.click)
        engineChanged()
    }

    /// Corona y botón lateral a la vez: hace lo mismo que el botón que haya en pantalla.
    fileprivate func hardwareButtonsPressed() {
        // Ignora rebotes: una pulsación doble no debe marcar dos cosas.
        guard case .active = state, let engine, Date().timeIntervalSince(lastHardwarePress) > 1 else { return }
        lastHardwarePress = Date()
        switch engine.phase {
        case .working where !engine.isHandsFree: markDone()
        case .resting where engine.canStartEarly: startNext()
        default: break
        }
    }

    private func engineChanged() {
        updateRunMeters()
        if engine?.phase == .finished { finish() } else { scheduleAlerts() }
    }

    func stopEarly() {
        engine?.stop(at: Date())
        finish()
    }

    func discard() {
        alerts?.cancel()
        isFinalizing = true
        session?.end()
        builder?.discardWorkout()
        reset()
    }

    func reset() {
        session = nil
        builder = nil
        engine = nil
        state = .idle
    }

    // MARK: Avisos y cortes automáticos

    /// Programa lo siguiente que hará el reloj: 3-2-1, fin de descanso, cambio de intervalo,
    /// fin de AMRAP o time cap.
    private func scheduleAlerts() {
        alerts?.cancel()
        guard let engine else { return }
        var moments: [(date: Date, haptic: WKHapticType?)] = []
        let deadline = engine.nextDeadline
        if let deadline {
            for seconds in [3.0, 2, 1] { moments.append((deadline.addingTimeInterval(-seconds), .click)) }
            moments.append((deadline, nil))
        }
        let upcoming = moments.filter { $0.date > Date() || $0.haptic == nil }.sorted { $0.date < $1.date }
        guard !upcoming.isEmpty else { return }

        alerts = Task {
            for moment in upcoming {
                let wait = moment.date.timeIntervalSinceNow
                if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
                guard !Task.isCancelled else { return }
                if let haptic = moment.haptic {
                    WKInterfaceDevice.current().play(haptic)
                } else {
                    timeReached(moment.date)
                    return
                }
            }
        }
    }

    private func timeReached(_ deadline: Date) {
        guard let events = engine?.tick(at: max(Date(), deadline)), let last = events.last else { return }
        switch last {
        // Fin de minuto en EMOM y fin de descanso: el aviso más fuerte: vibra y suena si no está en silencio.
        case .started: WKInterfaceDevice.current().play(engine?.block.format == .intervals ? .start : .notification)
        case .workEnded: WKInterfaceDevice.current().play(.stop)
        case .blockEnded, .finished: WKInterfaceDevice.current().play(.notification)
        }
        engineChanged()
    }

    // MARK: Final

    private func finish() {
        alerts?.cancel()
        guard let end = engine?.end else { return }
        state = .saving
        guard let session, healthMessage == nil else {
            Task { await finalize() }
            return
        }
        session.stopActivity(with: end)
        // El cierre normal llega por el delegado (.stopped). Esto evita quedarse bloqueado si no llega.
        Task {
            try? await Task.sleep(for: .seconds(5))
            await finalize()
        }
    }

    private func finalize() async {
        guard !isFinalizing, let engine, let end = engine.end else { return }
        isFinalizing = true

        if let builder, healthMessage == nil {
            try? await builder.endCollection(at: end)
        }
        let result = engine.result(heart: samples, kilocalories: kilocalories, distance: distance)

        // Primero los datos propios; así no dependen de que Salud responda bien.
        if !result.steps.isEmpty { Sync.shared.send(session: result) }

        if let builder, healthMessage == nil {
            let segments = result.steps.filter { $0.duration > 0 }.map {
                HKWorkoutEvent(type: .segment, dateInterval: DateInterval(start: $0.start, end: $0.end), metadata: nil)
            }
            if !segments.isEmpty { try? await builder.addWorkoutEvents(segments) }
            try? await builder.addMetadata([HKMetadataKeyWorkoutBrandName: engine.workout.name])
            do {
                _ = try await builder.finishWorkout()
            } catch {
                healthMessage = "No se pudo guardar en Salud. Los tiempos sí se han guardado."
            }
        }
        session?.end()
        state = .done(result)
    }

    // MARK: Datos en directo

    fileprivate func collect(bpm: Double?, date: Date?, kilocalories: Double?) {
        if let kilocalories { self.kilocalories = kilocalories }
        guard let bpm, let date else { return }
        heartRate = bpm
        guard samples.last?.date != date else { return }
        samples.append(HeartSample(date: date, bpm: bpm))
        averageHeartRate = samples.averageBPM
        maxHeartRate = max(maxHeartRate ?? 0, bpm)
    }

    fileprivate func collect(meters: Double, date: Date) {
        distance?.add(total: meters, at: date)
        updateRunMeters()
    }

    private func updateRunMeters() {
        runMeters = engine?.runStart.flatMap { distance?.meters(from: $0, to: Date()) }
    }

    fileprivate func sessionStopped() {
        guard case .saving = state else { return }
        Task { await finalize() }
    }

    fileprivate func sessionFailed() {
        healthMessage = "Salud ha detenido la sesión: solo se guardarán los tiempos."
    }
}

extension WorkoutManager: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState,
                                    from fromState: HKWorkoutSessionState, date: Date) {
        guard toState == .stopped else { return }
        Task { @MainActor in self.sessionStopped() }
    }

    /// watchOS no deja usar el botón lateral solo, pero avisa cuando se pulsa junto con la corona.
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didGenerate event: HKWorkoutEvent) {
        guard event.type == .pauseOrResumeRequest else { return }
        Task { @MainActor in self.hardwareButtonsPressed() }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in self.sessionFailed() }
    }
}

extension WorkoutManager: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let heart = HKQuantityType(.heartRate), energy = HKQuantityType(.activeEnergyBurned)
        var bpm: Double?, date: Date?, kcal: Double?
        if collectedTypes.contains(heart), let statistics = workoutBuilder.statistics(for: heart) {
            bpm = statistics.mostRecentQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
            date = statistics.mostRecentQuantityDateInterval()?.end
        }
        if collectedTypes.contains(energy), let statistics = workoutBuilder.statistics(for: energy) {
            kcal = statistics.sumQuantity()?.doubleValue(for: .kilocalorie())
        }
        let running = HKQuantityType(.distanceWalkingRunning)
        if collectedTypes.contains(running), let statistics = workoutBuilder.statistics(for: running),
           let meters = statistics.sumQuantity()?.doubleValue(for: .meter()) {
            let date = statistics.mostRecentQuantityDateInterval()?.end ?? Date()
            Task { @MainActor in self.collect(meters: meters, date: date) }
        }
        let values = (bpm, date, kcal)
        Task { @MainActor in self.collect(bpm: values.0, date: values.1, kilocalories: values.2) }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
