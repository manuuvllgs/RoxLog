import Foundation

/// Ejercicio al que se le puede poner un peso por defecto. Salen todos los de `ExerciseDictionary`, para que
/// siempre coincidan con lo que se lee en los entrenos; los de cardio no, porque no llevan peso.
struct LoadedExercise: Hashable, Identifiable, Sendable {
    let name: String
    /// Materiales con los que se puede hacer, además del habitual.
    let materials: [String]

    var id: String { name }

    /// Con el que se guarda el peso.
    func key(material: String?) -> String { material.map { "\(name) \($0)" } ?? name }

    private init(_ name: String) {
        self.name = name
        let folded = ExerciseDictionary.fold(name)
        // Los que ya dicen el material en el nombre no admiten otro.
        let hasOwn = ["kb ", "mancuerna", "barra", "saco", "sandbag", "disco", "d-ball", "balon", "trap bar", "goblet"].contains { folded.contains($0) }
        materials = hasOwn ? [] : ExerciseDictionary.equipment.map(\.name).filter { material in
            material != "con barra" && !["Zancadas", "Sentadillas"].contains(where: { $0 == name && material == "con saco" })
        }
    }

    private static let source: [ExerciseDictionary.Exercise] = {
        let cardio: [StationKind] = [.run, .skiErg, .row, .bike]
        let official = OfficialStation.allCases.map(\.name)
        return ExerciseDictionary.exercises
            .filter { !cardio.contains($0.kind) && !official.contains($0.name) }
            .sorted { ExerciseDictionary.fold($0.name) < ExerciseDictionary.fold($1.name) }
    }()

    static let all = source.map { LoadedExercise($0.name) }

    /// Busca en español o en inglés, y por abreviaturas.
    static func search(_ query: String) -> [LoadedExercise] {
        ExerciseDictionary.search(query, in: source).map { LoadedExercise($0.name) }
    }

    /// Material escrito en la búsqueda, para dejarlo ya elegido.
    func material(in query: String) -> String? {
        let text = ExerciseDictionary.unifyEquipment(ExerciseDictionary.fold(query))
        return materials.first { text.contains($0) }
    }
}
