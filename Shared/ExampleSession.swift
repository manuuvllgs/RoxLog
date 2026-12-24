import Foundation

/// Sesión inventada para enseñar cómo se ve un entreno terminado. Pasa por el mismo motor que las de verdad,
/// así que tiempos, rondas y puntuación cuadran. No se guarda en Salud.
enum ExampleSession {
    static let workout = Workout(name: "Ejemplo: carrera y fuerza", blocks: [
        Block(name: "", rounds: 4, stations: [
            Station(kind: .run, name: "Carrera", distanceMeters: 400),
            Station(kind: .sledPush, name: "Sled push", distanceMeters: 25, weightKg: 152),
            Station(kind: .wallBalls, name: "Wall balls", reps: 20, weightKg: 6),
            Station(kind: .farmersCarry, name: "Farmers carry", distanceMeters: 100, weightKg: 24, restSeconds: 90, notes: "2 × 24 kg")
        ], restAfterSeconds: 180),
        Block(name: "", stations: [
            Station(kind: .row, name: "Remo", distanceMeters: 200),
            Station(kind: .other, name: "Thrusters con mancuernas", reps: 10, weightKg: 15),
            Station(kind: .other, name: "Burpees", reps: 10)
        ], format: .amrap, limitSeconds: 480)
    ])

    /// Lo que se tarda en cada estación y la transición posterior, en segundos. El cansancio se nota ronda a ronda.
    private static let paces: [(work: Double, transition: Double)] = [
        (109, 9), (31, 11), (49, 8), (41, 0),
        (112, 10), (34, 12), (54, 9), (43, 0),
        (117, 11), (38, 14), (61, 10), (46, 0),
        (114, 12), (37, 13), (63, 9), (44, 0),
        (44, 5), (28, 4), (33, 6), (47, 6), (31, 5), (37, 7), (49, 7), (33, 6), (40, 8), (50, 6)
    ]
    /// Metros que habría medido el reloj en cada carrera de 400 m.
    private static let measured: [Double] = [391, 404, 396, 412]

    static func make(start: Date) -> SessionResult? {
        guard var engine = SessionEngine(workout: workout, start: start) else { return nil }
        var now = start
        for pace in paces {
            // El descanso planificado termina solo.
            if case .resting = engine.phase, let next = engine.autoStart { now = next; engine.tick(at: now) }
            now += pace.work
            engine.markDone(at: now)
            guard engine.phase != .finished else { break }
            if engine.autoStart == nil {
                now += pace.transition
                engine.startNext(at: now)
            }
        }
        // Lo que falte hasta el final del AMRAP.
        if let limit = engine.limitDate { engine.tick(at: limit) }
        guard engine.phase == .finished else { return nil }

        var result = engine.result(heart: heart(engine), kilocalories: 436)
        for (i, meters) in zip(result.steps.indices.filter { result.steps[$0].station.kind == .run }, measured) {
            result.steps[i].measuredMeters = meters
        }
        // La estación a medias, ya corregida en el iPhone.
        if let last = result.steps.indices.last, result.steps[last].isPartial { result.steps[last].station.reps = 8 }
        return result
    }

    /// Pulso cada 5 segundos: sube deprisa al trabajar, baja más despacio al parar y tiende a subir con el cansancio.
    private static func heart(_ engine: SessionEngine) -> [HeartSample] {
        guard let end = engine.end else { return [] }
        let length = end.timeIntervalSince(engine.start)
        var bpm = 98.0
        return stride(from: 0, through: length, by: 5).map { seconds in
            let date = engine.start.addingTimeInterval(seconds)
            let step = engine.results.first { $0.start <= date && date < $0.end }
            let effort: Double = switch step?.station.kind {
            case .run: 163
            case .sledPush: 171
            case .wallBalls: 168
            case .farmersCarry: 160
            case .row: 170
            case .other: 175
            default: 112
            }
            let target = effort + (step == nil ? 14 : 9) * seconds / length
            bpm += (target - bpm) * (target > bpm ? 0.15 : 0.075)
            // Variación pequeña y siempre igual, sin azar.
            let wobble = 1.3 * sin(seconds * 0.37) + 0.9 * sin(seconds * 0.113)
            return HeartSample(date: date, bpm: (bpm + wobble).rounded())
        }
    }
}
