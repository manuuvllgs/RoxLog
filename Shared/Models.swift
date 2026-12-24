import Foundation

/// Tipo de estación. Decide el icono y cómo se expresa el ritmo.
enum StationKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case run, skiErg, sledPush, sledPull, burpeeBroadJump, row, farmersCarry, lunges, wallBalls, bike, other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .run: "Carrera"
        case .skiErg: "SkiErg"
        case .sledPush: "Sled push"
        case .sledPull: "Sled pull"
        case .burpeeBroadJump: "Burpee broad jump"
        case .row: "Remo"
        case .farmersCarry: "Farmers carry"
        case .lunges: "Zancadas"
        case .wallBalls: "Wall balls"
        case .bike: "Bici"
        case .other: "Otro ejercicio"
        }
    }

    var symbol: String {
        switch self {
        case .run: "figure.run"
        case .skiErg: "figure.skiing.crosscountry"
        case .sledPush, .sledPull: "figure.strengthtraining.functional"
        case .burpeeBroadJump: "figure.jumprope"
        case .row: "figure.rower"
        case .farmersCarry: "figure.walk"
        case .lunges: "figure.strengthtraining.traditional"
        case .wallBalls: "figure.cross.training"
        case .bike: "figure.indoor.cycle"
        case .other: "dumbbell"
        }
    }

    /// Metros a los que se refiere el ritmo: 1000 en carrera y bici, 500 en remo y SkiErg, como en sus pantallas.
    var paceUnitMeters: Double? {
        switch self {
        case .run, .bike: 1000
        case .skiErg, .row: 500
        default: nil
        }
    }

    var paceUnitText: String {
        switch self {
        case .run: "/km"
        case .skiErg, .row: "/500 m"
        default: "/1000 m"
        }
    }

    /// Máquinas que cuentan calorías.
    var countsCalories: Bool { [.skiErg, .row, .bike].contains(self) }
}

/// Una estación o serie, tal y como está planificada.
struct Station: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var kind: StationKind = .other
    var name: String = ""
    var distanceMeters: Double?
    var reps: Int?
    var weightKg: Double?
    var calories: Int?
    var targetSeconds: Int?
    /// Descanso planificado al terminar esta estación.
    var restSeconds: Int?
    var notes: String?

    var title: String { name.isEmpty ? kind.displayName : name }

    /// "200 m · 9 kg"
    var targetText: String {
        var parts: [String] = []
        if let distanceMeters { parts.append(Format.distance(distanceMeters)) }
        if let reps { parts.append(reps == 1 ? "1 rep" : "\(reps) reps") }
        if let calories { parts.append("\(calories) cal") }
        if let targetSeconds { parts.append(Format.duration(Double(targetSeconds))) }
        if let weightKg { parts.append(Format.weight(weightKg)) }
        return parts.joined(separator: " · ")
    }
}

/// Cómo se mide un bloque.
enum BlockFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    /// Rondas, series, chipper o "for time", con time cap opcional.
    case rounds
    /// Tantas rondas como se pueda en un tiempo fijo.
    case amrap
    /// Cada minuto (o cada X) empieza un intervalo; lo que sobra es descanso.
    case emom
    /// Tiempo de trabajo y de descanso fijos: Tabata, 30/30, 40/20...
    case intervals

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .rounds: "Rondas / For time"
        case .amrap: "AMRAP"
        case .emom: "EMOM"
        case .intervals: "Intervalos / Tabata"
        }
    }

    /// El reloj manda: los intervalos empiezan y acaban solos.
    var isClocked: Bool { self == .emom || self == .intervals }
}

/// Grupo de estaciones con un mismo formato.
struct Block: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var name: String = ""
    /// Rondas; en intervalos, vueltas a todos los ejercicios.
    var rounds: Int = 1
    var stations: [Station] = []
    var format: BlockFormat = .rounds
    /// Time cap en rondas, duración en AMRAP y duración total en EMOM.
    var limitSeconds: Int?
    /// Duración de cada intervalo en EMOM y del trabajo en intervalos.
    var workSeconds: Int?
    /// Descanso entre intervalos (Tabata).
    var pauseSeconds: Int?
    /// EMOM: hacer todos los ejercicios en cada intervalo en vez de uno por intervalo.
    var allInEachInterval = false
    /// Descanso al terminar el bloque.
    var restAfterSeconds: Int?

    // MARK: Tiempos con valores por defecto seguros

    var workLength: Int { max(5, workSeconds ?? (format == .emom ? 60 : 20)) }
    var slotLength: Int { format == .intervals ? workLength + max(0, pauseSeconds ?? 10) : workLength }

    /// Número de intervalos en EMOM y Tabata.
    var slotCount: Int {
        switch format {
        case .emom: max(1, limitSeconds.map { $0 / workLength } ?? rounds)
        case .intervals: max(1, rounds) * max(1, stations.count)
        default: 0
        }
    }

    /// Segundos en los que se corta el bloque, si tiene límite.
    var limit: Int? {
        switch format {
        case .amrap: max(10, limitSeconds ?? 600)
        case .rounds: limitSeconds.flatMap { $0 > 0 ? $0 : nil }
        default: nil
        }
    }

    /// "AMRAP 12:00", "EMOM 10:00", "3 rondas · cap 20:00"
    var formatText: String {
        func time(_ s: Int) -> String { Format.duration(Double(s)) }
        switch format {
        case .rounds:
            var parts: [String] = []
            if rounds > 1 { parts.append("\(rounds) rondas") }
            if let limit { parts.append("cap \(time(limit))") }
            return parts.joined(separator: " · ")
        case .amrap: return "AMRAP \(time(limit ?? 600))"
        case .emom:
            return workLength == 60 ? "EMOM \(time(slotCount * 60))" : "Cada \(time(workLength)) × \(slotCount)"
        case .intervals: return "\(workLength)/\(slotLength - workLength) s × \(slotCount)"
        }
    }

    var title: String { [name, formatText].filter { !$0.isEmpty }.joined(separator: " · ") }

    /// Estaciones en orden. En AMRAP, solo una ronda porque no se sabe cuántas saldrán.
    func plannedSteps() -> [PlannedStep] {
        guard !stations.isEmpty else { return [] }
        func step(_ station: Station, _ round: Int, _ total: Int) -> PlannedStep {
            PlannedStep(index: 0, station: station, blockName: name, round: round, totalRounds: total)
        }
        switch format {
        case .rounds:
            let total = max(1, rounds)
            return (1...total).flatMap { r in stations.map { step($0, r, total) } }
        case .amrap:
            return stations.map { step($0, 1, 0) }
        case .emom, .intervals:
            return (0..<slotCount).flatMap { slot in
                format == .emom && allInEachInterval
                    ? stations.map { step($0, slot + 1, slotCount) }
                    : [step(stations[slot % stations.count], slot + 1, slotCount)]
            }
        }
    }
}

extension Block {
    /// Lee también entrenos guardados antes de que existieran los formatos.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        rounds = try c.decode(Int.self, forKey: .rounds)
        stations = try c.decode([Station].self, forKey: .stations)
        format = try c.decodeIfPresent(BlockFormat.self, forKey: .format) ?? .rounds
        limitSeconds = try c.decodeIfPresent(Int.self, forKey: .limitSeconds)
        workSeconds = try c.decodeIfPresent(Int.self, forKey: .workSeconds)
        pauseSeconds = try c.decodeIfPresent(Int.self, forKey: .pauseSeconds)
        allInEachInterval = try c.decodeIfPresent(Bool.self, forKey: .allInEachInterval) ?? false
        restAfterSeconds = try c.decodeIfPresent(Int.self, forKey: .restAfterSeconds)
    }
}

struct Workout: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var name: String = "Entreno"
    var createdAt = Date()
    var blocks: [Block] = []
    /// Modo competición: al marcar "Hecho" empieza directamente la siguiente estación.
    var continuous = false

    /// Todas las estaciones en orden, con rondas e intervalos ya desplegados.
    var steps: [PlannedStep] { PlannedStep.numbered(blocks.flatMap { $0.plannedSteps() }) }

    var summary: String {
        let timed = blocks.map(\.formatText).filter { !$0.isEmpty }
        let count = steps.count
        return timed.isEmpty ? (count == 1 ? "1 estación" : "\(count) estaciones") : timed.joined(separator: " + ")
    }

    /// Orden oficial de Hyrox, sin pesos: los pone `withDefaultWeights` según la categoría.
    static func hyroxSimulation() -> Workout {
        func run() -> Station { Station(kind: .run, name: "Carrera", distanceMeters: 1000) }
        let stations: [Station] = [
            Station(kind: .skiErg, name: "SkiErg", distanceMeters: 1000),
            Station(kind: .sledPush, name: "Sled push", distanceMeters: 50),
            Station(kind: .sledPull, name: "Sled pull", distanceMeters: 50),
            Station(kind: .burpeeBroadJump, name: "Burpee broad jump", distanceMeters: 80),
            Station(kind: .row, name: "Remo", distanceMeters: 1000),
            Station(kind: .farmersCarry, name: "Farmers carry", distanceMeters: 200),
            Station(kind: .lunges, name: "Zancadas con saco", distanceMeters: 100),
            Station(kind: .wallBalls, name: "Wall balls", reps: 100)
        ]
        return Workout(name: "Simulacro Hyrox",
                       blocks: [Block(stations: stations.flatMap { [run(), $0] })],
                       continuous: true)
    }
}

struct PlannedStep: Codable, Identifiable, Hashable, Sendable {
    var index: Int
    var station: Station
    var blockName: String
    var round: Int
    /// 0 en AMRAP: no se sabe cuántas habrá.
    var totalRounds: Int
    var id: Int { index }
    var roundLabel: String { totalRounds == 1 ? "" : "R\(round)" }

    static func numbered(_ steps: [PlannedStep]) -> [PlannedStep] {
        steps.enumerated().map { i, step in
            var step = step
            step.index = i
            return step
        }
    }
}

struct HeartSample: Codable, Hashable, Sendable {
    var date: Date
    var bpm: Double
}

/// Lo que ha pasado de verdad en una estación.
struct StepResult: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    /// Editable después en el iPhone si no se completó lo planificado.
    var station: Station
    var blockName: String
    var round: Int
    var totalRounds: Int
    var start: Date
    var end: Date
    var averageHeartRate: Double?
    var maxHeartRate: Double?
    /// Descanso o transición hasta la siguiente estación.
    var restAfter: TimeInterval?
    /// Cómo acabó; vacío en sesiones antiguas, que siempre se marcaban a mano.
    var ending: StepEnding?
    /// Posición del bloque dentro del entreno.
    var blockIndex: Int?
    /// En carreras, lo que ha medido el reloj. Es una estimación.
    var measuredMeters: Double?

    var roundLabel: String { totalRounds == 1 ? "" : "R\(round)" }
    var isPartial: Bool { ending == .partial }

    var duration: TimeInterval { end.timeIntervalSince(start) }

    /// "objetivo 200 m · reloj 195 m" en carreras medidas; en lo demás, el objetivo sin más.
    var distanceText: String {
        guard let measuredMeters else { return station.targetText }
        let watch = "reloj \(Format.distance(measuredMeters))"
        return station.targetText.isEmpty ? watch : "objetivo \(station.targetText) · \(watch)"
    }

    /// Ritmo por km según los metros del reloj, no según el objetivo.
    var measuredPaceText: String? {
        guard let measuredMeters, measuredMeters >= Format.minimumPaceMeters, duration > 0 else { return nil }
        return Format.duration(duration / measuredMeters * 1000) + " /km"
    }

    /// Metros de la estación: los planificados o, si no hay, los medidos.
    var meters: Double? { station.distanceMeters ?? measuredMeters }

    /// El ritmo sale de lo medido por el reloj porque no había distancia planificada.
    var isMeasuredPace: Bool { station.distanceMeters == nil && measuredMeters != nil }

    /// Segundos por unidad de ritmo, con la distancia planificada y el tiempo real.
    var pace: TimeInterval? {
        guard let unit = station.kind.paceUnitMeters, let meters, duration > 0 else { return nil }
        if isMeasuredPace {
            guard meters >= Format.minimumPaceMeters else { return nil }
        } else {
            // Si acabó el reloj y no tú, el tiempo no es el de la serie.
            guard ending != .clock, meters > 0 else { return nil }
        }
        return duration / meters * unit
    }

    /// En las máquinas, cuando el objetivo son calorías y no metros.
    var caloriesPerMinute: Double? {
        // Si acabó el reloj y no tú, no se sabe cuántas hiciste.
        guard ending != .clock, station.kind.countsCalories, station.distanceMeters == nil,
              let calories = station.calories, calories > 0, duration > 0 else { return nil }
        return Double(calories) / duration * 60
    }

    /// Ritmo o, si va por calorías, calorías por minuto.
    var paceText: String? {
        guard let pace else { return caloriesPerMinute.map { "\(Format.number(($0 * 10).rounded() / 10)) cal/min" } }
        return (isMeasuredPace ? "≈ " : "") + Format.duration(pace) + " " + station.kind.paceUnitText
    }
}

enum StepEnding: String, Codable, Sendable {
    /// Marcada con "Hecho".
    case done
    /// Se acabó el intervalo sin marcarla; se da por hecha.
    case clock
    /// El tiempo del bloque terminó a mitad.
    case partial
}

/// Resultado de un bloque: tiempo, rondas o intervalos según su formato.
struct BlockResult: Codable, Identifiable, Hashable, Sendable {
    var index: Int
    var title: String
    var format: BlockFormat
    var stationCount: Int
    var start: Date
    var end: Date
    /// Se llegó al time cap sin acabar.
    var hitCap = false
    var id: Int { index }

    /// Se calcula con las estaciones para que cambie al corregirlas en el iPhone.
    func score(_ allSteps: [StepResult]) -> String {
        let steps = allSteps.filter { $0.blockIndex == index }
        switch format {
        case .rounds:
            return hitCap ? "Time cap · " + roundsText(steps) : Format.duration(end.timeIntervalSince(start))
        case .amrap: return roundsText(steps)
        case .emom, .intervals:
            let count = Set(steps.map(\.round)).count
            return count == 1 ? "1 intervalo" : "\(count) intervalos"
        }
    }

    /// "5 rondas + 12 reps", la puntuación habitual de un AMRAP.
    private func roundsText(_ steps: [StepResult]) -> String {
        let complete = steps.filter { !$0.isPartial }
        let rounds = stationCount > 0 ? complete.count / stationCount : 0
        let extra = complete.suffix(complete.count - rounds * stationCount)
        let partialReps = steps.last(where: \.isPartial)?.station.reps ?? 0
        var text = rounds == 1 ? "1 ronda" : "\(rounds) rondas"
        if extra.allSatisfy({ $0.station.reps != nil }) {
            let reps = extra.compactMap(\.station.reps).reduce(0, +) + partialReps
            if reps > 0 { text += " + \(reps) reps" }
        } else {
            text += extra.count == 1 ? " + 1 estación" : " + \(extra.count) estaciones"
            if partialReps > 0 { text += " + \(partialReps) reps" }
        }
        return text
    }
}

struct SessionResult: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var workoutName: String
    var start: Date
    var end: Date
    var steps: [StepResult]
    var heart: [HeartSample] = []
    var activeKilocalories: Double?
    var blocks: [BlockResult]?

    /// Bloques cuya puntuación dice algo más que el tiempo total.
    var scoredBlocks: [BlockResult] {
        let all = blocks ?? []
        return all.count > 1 || all.contains { $0.format != .rounds || $0.hitCap } ? all : []
    }

    var duration: TimeInterval { end.timeIntervalSince(start) }
    var averageHeartRate: Double? { heart.averageBPM }
    var maxHeartRate: Double? { heart.map(\.bpm).max() }

    /// Suma de lo que midió el reloj en las carreras; nil si no midió ninguna.
    var measuredRunDistance: Double? {
        let measured = steps.compactMap(\.measuredMeters)
        return measured.isEmpty ? nil : measured.reduce(0, +)
    }

    var runDistance: Double {
        steps.filter { $0.station.kind == .run }.compactMap(\.meters).reduce(0, +)
    }

    /// Rellena la frecuencia cardíaca de cada estación a partir de las muestras.
    mutating func fillHeartRates() {
        for i in steps.indices {
            let inStep = heart.filter { $0.date >= steps[i].start && $0.date <= steps[i].end }
            steps[i].averageHeartRate = inStep.averageBPM
            steps[i].maxHeartRate = inStep.map(\.bpm).max()
        }
    }
}

extension Array where Element == HeartSample {
    var averageBPM: Double? {
        isEmpty ? nil : map(\.bpm).reduce(0, +) / Double(count)
    }
}

enum Format {
    /// Con menos metros medidos, el ritmo aún no es fiable.
    static let minimumPaceMeters = 40.0

    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? "\(h):\(pad(m)):\(pad(s))" : "\(m):\(pad(s))"
    }

    static func distance(_ meters: Double) -> String {
        meters >= 1000 ? "\(number(meters / 1000)) km" : "\(number(meters)) m"
    }

    static func weight(_ kg: Double) -> String { "\(number(kg)) kg" }

    static func bpm(_ value: Double?) -> String {
        guard let value else { return "–" }
        return "\(Int(value.rounded()))"
    }

    /// Hasta dos decimales, con coma y sin ceros sobrantes.
    static func number(_ value: Double) -> String {
        let hundredths = Int((value * 100).rounded())
        let whole = hundredths / 100, rest = hundredths % 100
        if rest == 0 { return "\(whole)" }
        return rest % 10 == 0 ? "\(whole),\(rest / 10)" : "\(whole),\(pad(rest))"
    }

    private static func pad(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
}
