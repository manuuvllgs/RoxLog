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

    var kind: StationKind {
        switch self {
        case .sledPush: .sledPush
        case .sledPull: .sledPull
        case .farmersCarry: .farmersCarry
        case .sandbagLunges: .lunges
        case .wallBalls: .wallBalls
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

    func note(_ division: Division) -> String? {
        self == .farmersCarry ? "2 × \(Format.weight(kilograms(division)))" : nil
    }

    func text(_ division: Division) -> String { note(division) ?? Format.weight(kilograms(division)) }
}

extension Station {
    /// Solo si es la prueba tal cual: "Wall balls con chaleco" o unas zancadas sin saco no cuentan.
    var official: OfficialStation? {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            return kind == .lunges ? nil : OfficialStation.allCases.first { $0.kind == kind }
        }
        let known = ExerciseDictionary.canonical(name)
        return OfficialStation.allCases.first { $0.kind == kind && $0.name == known.name }
    }

    /// Pone el peso oficial si no hay ninguno escrito.
    mutating func fillOfficialWeight(_ division: Division?) {
        guard weightKg == nil, let division, let official else { return }
        weightKg = official.kilograms(division)
        if notes == nil { notes = official.note(division) }
    }

    /// Quita el peso si es el que se puso por defecto.
    mutating func clearOfficialWeight(_ division: Division?) {
        guard let division, let official, weightKg == official.kilograms(division) else { return }
        weightKg = nil
        if notes == official.note(division) { notes = nil }
    }

    /// Cambia de ejercicio y ajusta el peso por defecto; uno escrito a mano se respeta.
    mutating func change(to newKind: StationKind, division: Division?) {
        guard newKind != kind else { return }
        clearOfficialWeight(division)
        // El nombre del ejercicio anterior ya no vale; uno inventado sí.
        if kind != .other, ExerciseDictionary.canonical(name).kind == kind { name = "" }
        kind = newKind
        fillOfficialWeight(division)
    }

    /// Zancadas con el saco de la prueba o sin él.
    mutating func setSandbag(_ on: Bool, division: Division?) {
        clearOfficialWeight(division)
        name = on ? OfficialStation.sandbagLunges.name : ""
        fillOfficialWeight(division)
    }
}

extension Workout {
    func withOfficialWeights(_ division: Division?) -> Workout {
        var copy = self
        for b in copy.blocks.indices {
            for s in copy.blocks[b].stations.indices { copy.blocks[b].stations[s].fillOfficialWeight(division) }
        }
        return copy
    }
}
