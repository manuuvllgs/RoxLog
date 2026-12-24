import Foundation

/// Lógica del entreno para todos los formatos. No depende del reloj ni de HealthKit.
///
/// Hay dos formas de avanzar: tú, con `markDone` y `startNext`, y el tiempo, con `tick`,
/// que aplica los cortes de `nextDeadline` con su hora exacta aunque se llame tarde.
struct SessionEngine: Sendable {
    enum Phase: Equatable, Sendable {
        case working(since: Date)
        case resting(since: Date)
        case finished
    }

    enum Event: Equatable, Sendable {
        case started, workEnded, blockEnded, finished
    }

    let workout: Workout
    let blocks: [Block]
    let start: Date
    private(set) var phase: Phase
    private(set) var results: [StepResult] = []
    private(set) var blockResults: [BlockResult] = []
    private(set) var end: Date?

    private(set) var blockIndex = 0
    private(set) var round = 1
    private(set) var stationIndex = 0
    /// Intervalo actual en EMOM y Tabata, desde 0.
    private(set) var slot = 0
    /// Vacío mientras se espera a empezar un bloque.
    private(set) var blockStart: Date?
    /// Estados anteriores a cada "Hecho" que aún se puede deshacer.
    private var history: [SessionEngine] = []

    init?(workout: Workout, start: Date) {
        let blocks = workout.blocks.filter { !$0.stations.isEmpty }
        guard !blocks.isEmpty else { return nil }
        self.workout = workout
        self.blocks = blocks
        self.start = start
        phase = .working(since: start)
        begin(at: start)
    }

    // MARK: Consultas

    var block: Block { blocks[blockIndex] }
    var canUndo: Bool { !history.isEmpty && phase != .finished }

    /// Estación en curso o, si se está descansando, la siguiente.
    var current: PlannedStep {
        PlannedStep(index: 0, station: block.stations[stationIndex], blockName: block.name,
                    round: block.format.isClocked ? slot + 1 : round, totalRounds: totalRounds)
    }

    private var totalRounds: Int {
        switch block.format {
        case .rounds: max(1, block.rounds)
        case .amrap: 0
        case .emom, .intervals: block.slotCount
        }
    }

    /// "3/6 · R2", "Ronda 4" o "Intervalo 3/10"
    var positionText: String {
        switch block.format {
        case .rounds:
            let place = "\((round - 1) * block.stations.count + stationIndex + 1)/\(totalRounds * block.stations.count)"
            return totalRounds > 1 ? "\(place) · R\(round)" : place
        case .amrap: return "Ronda \(round)"
        case .emom: return block.workLength == 60 ? "Min \(slot + 1)/\(totalRounds)" : "\(slot + 1) de \(totalRounds)"
        case .intervals: return "Serie \(slot + 1)/\(totalRounds)"
        }
    }

    /// Momento en que se corta el bloque por AMRAP o time cap.
    var limitDate: Date? {
        guard let blockStart, let limit = block.limit else { return nil }
        return blockStart.addingTimeInterval(Double(limit))
    }

    /// EMOM: solo cuenta atrás y ejercicio que toca, sin nada que pulsar.
    var isHandsFree: Bool { block.format == .emom }

    /// Lo que se hace ahora: un ejercicio, o todos los del intervalo en un EMOM que los junta.
    var currentStations: [Station] {
        block.format == .emom && block.allInEachInterval ? block.stations : [current.station]
    }

    /// Inicio del siguiente intervalo de un Tabata mientras se espera.
    private var slotWait: Date? {
        guard case .resting = phase, blockStart != nil, block.format.isClocked else { return nil }
        return slotStart(slot)
    }

    /// Descanso planificado de la pausa actual, entre estaciones, rondas o bloques.
    var plannedRest: Int? {
        guard case .resting = phase, slotWait == nil else { return nil }
        if blockStart == nil, blockIndex > 0, let rest = blocks[blockIndex - 1].restAfterSeconds { return rest }
        return results.last?.station.restSeconds
    }

    /// Cuándo empieza solo lo siguiente: al acabar el descanso planificado o en el próximo intervalo.
    /// Vacío en una transición sin descanso, que terminas tú con "Empezar".
    var autoStart: Date? {
        if let slotWait { return slotWait }
        guard case .resting(let since) = phase, let rest = plannedRest, rest > 0 else { return nil }
        return since.addingTimeInterval(Double(rest))
    }

    /// Un descanso normal se puede acortar; un intervalo no.
    var canStartEarly: Bool { slotWait == nil }

    /// Próximo cambio que hace el reloj sin tocar nada.
    var nextDeadline: Date? {
        switch phase {
        case .finished: return nil
        case .resting: return [autoStart, limitDate].compactMap { $0 }.min()
        case .working:
            guard block.format.isClocked else { return limitDate }
            return slotStart(slot)?.addingTimeInterval(Double(block.workLength))
        }
    }

    /// Lo que falta, sin contar la estación en curso. En AMRAP, el resto de la ronda.
    var remaining: [PlannedStep] {
        if phase == .finished { return [] }
        var now = block.plannedSteps()
        let done: Int
        switch block.format {
        case .rounds: done = (round - 1) * block.stations.count + stationIndex
        case .amrap: done = stationIndex
        case .emom, .intervals: done = block.allInEachInterval && block.format == .emom
            ? slot * block.stations.count : slot
        }
        var isWorking = false
        if case .working = phase { isWorking = true }
        now = Array(now.dropFirst(done + (isWorking ? currentStations.count : 0)))
        if block.format == .amrap {
            for i in now.indices { now[i].round = round }
        }
        return PlannedStep.numbered(now + blocks.dropFirst(blockIndex + 1).flatMap { $0.plannedSteps() })
    }

    /// Estación que viene después de la actual, para mostrarla en pantalla.
    var next: PlannedStep? {
        if let first = remaining.first, block.format != .amrap || stationIndex + 1 < block.stations.count {
            return first
        }
        guard block.format == .amrap else { return nil }
        return PlannedStep(index: 0, station: block.stations[0], blockName: block.name, round: round + 1, totalRounds: 0)
    }

    /// Segundos de más (+) o de menos (-) frente a la vez anterior del mismo ejercicio y objetivo.
    func change(for result: StepResult) -> Int? {
        guard result.ending == .done, let i = results.firstIndex(where: { $0.id == result.id }),
              let previous = results[..<i].last(where: {
                  $0.ending == .done && $0.station.title == result.station.title
                      && $0.station.targetText == result.station.targetText
              }) else { return nil }
        return Int(result.duration.rounded()) - Int(previous.duration.rounded())
    }

    /// Metros de carrera ya completados.
    var runDistance: Double {
        results.filter { $0.station.kind == .run }.compactMap(\.station.distanceMeters).reduce(0, +)
    }

    // MARK: Lo que haces tú

    mutating func markDone(at now: Date) {
        tick(at: now)
        guard case .working = phase, !isHandsFree else { return }
        var snapshot = self
        snapshot.history = []
        record(.done, at: now)
        advance(at: now)
        history.append(snapshot)
    }

    mutating func startNext(at now: Date) {
        tick(at: now)
        guard case .resting = phase, canStartEarly else { return }
        closeRest(at: now)
        begin(at: now)
    }

    /// Deshace el último "Hecho": la estación sigue contando desde su inicio original.
    mutating func undo(at now: Date) {
        guard canUndo, var previous = history.last else { return }
        previous.history = Array(history.dropLast())
        self = previous
        tick(at: now)
    }

    /// Termina antes de tiempo. La estación a medias no se guarda.
    mutating func stop(at now: Date) {
        tick(at: now)
        guard phase != .finished else { return }
        closeBlock(at: now, hitCap: false)
        phase = .finished
        end = now
    }

    // MARK: Lo que hace el tiempo

    @discardableResult
    mutating func tick(at now: Date) -> [Event] {
        var events: [Event] = []
        while let deadline = nextDeadline, deadline <= now {
            history = []
            events.append(apply(deadline))
        }
        return events
    }

    private mutating func apply(_ deadline: Date) -> Event {
        // Si coincide con el límite, manda el límite.
        if let autoStart, limitDate.map({ autoStart < $0 }) ?? true {
            closeRest(at: deadline)
            begin(at: deadline)
            return .started
        }
        guard block.format.isClocked else {
            // Fin del AMRAP o time cap.
            if case .working(let since) = phase, deadline.timeIntervalSince(since) >= 1 {
                record(.partial, at: deadline)
            } else {
                closeRest(at: deadline)
            }
            endBlock(at: deadline, hitCap: block.format == .rounds)
            return phase == .finished ? .finished : .blockEnded
        }
        // Fin del trabajo de un intervalo.
        for station in currentStations { record(.clock, station: station, at: deadline) }
        guard slot + 1 < block.slotCount else {
            endBlock(at: deadline, hitCap: false)
            return phase == .finished ? .finished : .blockEnded
        }
        moveToSlot(slot + 1)
        if block.slotLength > block.workLength {
            phase = .resting(since: deadline)
            return .workEnded
        }
        phase = .working(since: deadline)
        return .started
    }

    // MARK: Avance

    private func slotStart(_ slot: Int) -> Date? {
        blockStart?.addingTimeInterval(Double(slot * block.slotLength))
    }

    private mutating func moveToSlot(_ new: Int) {
        slot = new
        stationIndex = block.format == .emom && block.allInEachInterval ? 0 : new % block.stations.count
    }

    /// Pasa a lo siguiente después de un "Hecho".
    private mutating func advance(at now: Date) {
        if block.format.isClocked {
            if slot + 1 < block.slotCount {
                moveToSlot(slot + 1)
                phase = .resting(since: now)
            } else {
                endBlock(at: now, hitCap: false)
            }
            return
        }
        let rest = block.stations[stationIndex].restSeconds ?? 0
        if stationIndex + 1 < block.stations.count {
            stationIndex += 1
        } else if block.format == .amrap || round < max(1, block.rounds) {
            stationIndex = 0
            round += 1
        } else {
            endBlock(at: now, hitCap: false)
            return
        }
        // Sin descanso, la transición se cuenta aparte para no sumarla a la estación.
        let goesOn = rest == 0 && workout.continuous
        phase = goesOn ? .working(since: now) : .resting(since: now)
    }

    private mutating func begin(at now: Date) {
        if blockStart == nil {
            blockStart = now
            blockResults.append(BlockResult(index: blockIndex, title: block.title, format: block.format,
                                            stationCount: block.stations.count, start: now, end: now))
        }
        phase = .working(since: now)
    }

    private mutating func closeBlock(at now: Date, hitCap: Bool) {
        guard blockStart != nil, !blockResults.isEmpty else { return }
        blockResults[blockResults.count - 1].end = now
        blockResults[blockResults.count - 1].hitCap = hitCap
    }

    private mutating func endBlock(at now: Date, hitCap: Bool) {
        let rest = block.restAfterSeconds ?? results.last?.station.restSeconds ?? 0
        closeBlock(at: now, hitCap: hitCap)
        guard blockIndex + 1 < blocks.count else {
            phase = .finished
            end = now
            return
        }
        blockIndex += 1
        round = 1
        stationIndex = 0
        slot = 0
        blockStart = nil
        phase = .resting(since: now)
        if workout.continuous && rest == 0 { begin(at: now) }
    }

    private mutating func closeRest(at now: Date) {
        guard case .resting(let since) = phase, !results.isEmpty else { return }
        results[results.count - 1].restAfter = now.timeIntervalSince(since)
    }

    private mutating func record(_ ending: StepEnding, station recorded: Station? = nil, at now: Date) {
        guard case .working(let since) = phase else { return }
        let step = current
        var station = recorded ?? step.station
        if ending == .partial {
            // No se sabe hasta dónde se llegó: se rellena después en el iPhone.
            let planned = station.targetText
            station.distanceMeters = nil
            station.reps = nil
            station.calories = nil
            if !planned.isEmpty { station.notes = "Previsto: \(planned)" }
        }
        results.append(StepResult(station: station, blockName: step.blockName, round: step.round,
                                  totalRounds: step.totalRounds, start: since, end: now,
                                  ending: ending, blockIndex: blockIndex))
    }

    /// Inicio de la carrera en curso; nil si ahora no se corre.
    var runStart: Date? {
        guard case .working(let since) = phase, currentStations.count == 1, current.station.kind == .run else { return nil }
        return since
    }

    func result(heart: [HeartSample], kilocalories: Double?, distance: DistanceTrack? = nil) -> SessionResult {
        var steps = results
        for i in steps.indices where steps[i].station.kind == .run {
            steps[i].measuredMeters = distance?.meters(from: steps[i].start, to: steps[i].end)?.rounded()
        }
        var result = SessionResult(workoutName: workout.name, start: start, end: end ?? start,
                                   steps: steps, heart: heart.sorted { $0.date < $1.date },
                                   activeKilocalories: kilocalories, blocks: blockResults)
        result.fillHeartRates()
        return result
    }
}
