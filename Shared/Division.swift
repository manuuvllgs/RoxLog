import Foundation

/// Categoría individual en la que se compite. Decide el peso oficial de cada prueba.
struct Division: Codable, Hashable, Sendable {
    enum Sex: String, Codable, Sendable { case men, women }
    enum Level: String, Codable, Sendable { case open, pro }

    var sex: Sex
    var level: Level
}

/// Pruebas de Hyrox que llevan peso.
enum OfficialStation: CaseIterable, Identifiable, Sendable {
    case sledPush, sledPull, farmersCarry, sandbagLunges, wallBalls

    var id: Self { self }

    /// Nombre en `ExerciseDictionary`.
    var name: String {
        switch self {
        case .sledPush: "Sled push"
        case .sledPull: "Sled pull"
        case .farmersCarry: "Farmers carry"
        case .sandbagLunges: "Zancadas con saco"
        case .wallBalls: "Wall balls"
        }
    }

    /// Kg oficiales: temporada 2026. Los trineos, con el trineo incluido; en farmers, cada pesa.
    func kilograms(_ division: Division) -> Double {
        // Mujer open, hombre open y mujer pro (son iguales), hombre pro.
        let weights: (Double, Double, Double) = switch self {
        case .sledPush: (102, 152, 202)
        case .sledPull: (78, 103, 153)
        case .farmersCarry: (16, 24, 32)
        case .sandbagLunges: (10, 20, 30)
        case .wallBalls: (4, 6, 9)
        }
        return switch (division.sex, division.level) {
        case (.women, .open): weights.0
        case (.men, .open), (.women, .pro): weights.1
        case (.men, .pro): weights.2
        }
    }
}

/// De dónde salen los pesos por defecto.
enum DefaultWeights: Hashable, Sendable {
    case official(Division)
    /// Perfil propio: kg por ejercicio, con el nombre que da `ExerciseDictionary.weightKey`.
    case custom([String: Double])

    func kilograms(for exercise: String) -> Double? {
        switch self {
        case .official(let division): OfficialStation.allCases.first { $0.name == exercise }?.kilograms(division)
        case .custom(let weights): weights[exercise]
        }
    }

    /// En farmers, el peso es el de cada pesa.
    func note(for exercise: String) -> String? {
        guard exercise == OfficialStation.farmersCarry.name, let kg = kilograms(for: exercise) else { return nil }
        return "2 × \(Format.weight(kg))"
    }
}

extension Station {
    /// Nombre en el diccionario, solo si es ese ejercicio tal cual: "Wall balls con chaleco" es otro.
    var exerciseName: String? {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return kind == .other ? nil : kind.displayName }
        let known = ExerciseDictionary.canonical(name)
        return known.kind == kind || kind == .other ? ExerciseDictionary.weightKey(name) : nil
    }

    var isSandbagLunge: Bool { exerciseName == OfficialStation.sandbagLunges.name }

    /// Pone el peso por defecto si no hay ninguno escrito.
    mutating func fillDefaultWeight(_ weights: DefaultWeights?) {
        guard weightKg == nil, let weights, let exerciseName, let kg = weights.kilograms(for: exerciseName) else { return }
        weightKg = kg
        if notes == nil { notes = weights.note(for: exerciseName) }
    }

    /// Quita el peso si es el que se puso por defecto.
    mutating func clearDefaultWeight(_ weights: DefaultWeights?) {
        guard let weights, let exerciseName, let kg = weights.kilograms(for: exerciseName), weightKg == kg else { return }
        weightKg = nil
        if notes == weights.note(for: exerciseName) { notes = nil }
    }

    /// Si la nota dice "2 × 24 kg" y cambia el peso, la nota también.
    mutating func updateWeightNote(from old: Double?) {
        guard let old, notes == "2 × \(Format.weight(old))" else { return }
        notes = weightKg.map { "2 × \(Format.weight($0))" }
    }

    /// Cambia de ejercicio y ajusta el peso por defecto; uno escrito a mano se respeta.
    mutating func change(to newKind: StationKind, weights: DefaultWeights?) {
        guard newKind != kind else { return }
        clearDefaultWeight(weights)
        // El nombre del ejercicio anterior ya no vale; uno inventado sí.
        if kind != .other, ExerciseDictionary.canonical(name).kind == kind { name = "" }
        kind = newKind
        fillDefaultWeight(weights)
    }

    /// Zancadas con el saco de la prueba o sin él.
    mutating func setSandbag(_ on: Bool, weights: DefaultWeights?) {
        clearDefaultWeight(weights)
        name = on ? OfficialStation.sandbagLunges.name : ""
        fillDefaultWeight(weights)
    }
}

extension Workout {
    func withDefaultWeights(_ weights: DefaultWeights?) -> Workout {
        var copy = self
        for b in copy.blocks.indices {
            for s in copy.blocks[b].stations.indices { copy.blocks[b].stations[s].fillDefaultWeight(weights) }
        }
        return copy
    }
}

extension SessionResult {
    /// Las otras rondas de la misma estación.
    private func otherRounds(of step: StepResult) -> [Int] {
        steps.indices.filter {
            steps[$0].id != step.id && steps[$0].blockIndex == step.blockIndex
                && steps[$0].station.kind == step.station.kind && steps[$0].station.title == step.station.title
        }
    }

    func hasOtherWeights(than step: StepResult) -> Bool {
        otherRounds(of: step).contains { steps[$0].station.weightKg != step.station.weightKg }
    }

    mutating func copyWeight(of step: StepResult) {
        for i in otherRounds(of: step) {
            let old = steps[i].station.weightKg
            steps[i].station.weightKg = step.station.weightKg
            steps[i].station.updateWeightNote(from: old)
        }
    }
}
