import FoundationModels
import UIKit
import Vision

/// Convierte una foto en un entreno, todo dentro del iPhone:
/// 1. iOS 27 con Apple Intelligence: la IA ve la foto (con el texto reconocido como ayuda).
/// 2. iOS 26 con Apple Intelligence: la IA ordena el texto reconocido.
/// 3. Sin Apple Intelligence: reglas propias sobre el texto reconocido.
enum PhotoReader {
    struct Result {
        var workout: Workout
        var note: String
    }

    enum ReadError: LocalizedError {
        case nothingFound
        var errorDescription: String? {
            "No he encontrado ningún ejercicio en la foto. Prueba con más luz o más cerca, o pega el texto."
        }
    }

    static func read(_ image: UIImage) async throws -> Result {
        guard let cgImage = image.uprightCGImage(maxSide: 2400) else { throw ReadError.nothingFound }
        let text = (try? await recognizeText(in: cgImage)) ?? ""

        if case .available = SystemLanguageModel.default.availability {
            #if compiler(>=6.4)
            if #available(iOS 27.0, *),
               let workout = try? await readWithVision(cgImage, text: text), !workout.blocks.isEmpty {
                return Result(workout: workout, note: "Leído por la IA del iPhone. Revísalo antes de guardar.")
            }
            #endif
            if !text.isEmpty, let workout = try? await readWithText(text), !workout.blocks.isEmpty {
                return Result(workout: workout, note: "Leído a partir del texto de la foto. Revísalo antes de guardar.")
            }
        }

        let workout = TextParser.parse(text)
        guard !workout.blocks.isEmpty else { throw ReadError.nothingFound }
        return Result(workout: workout, note: "Leído sin IA, solo con reglas. Revísalo con más atención.")
    }

    // MARK: Texto de la foto

    private static func recognizeText(in image: CGImage) async throws -> String {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = [Locale.Language(identifier: "es-ES"), Locale.Language(identifier: "en-US")]
        request.customWords = ExerciseDictionary.customWords
        let observations = try await request.perform(on: image)
        return observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    // MARK: IA

    private static let instructions = """
        Extraes entrenos de Hyrox escritos en español o inglés, a menudo a mano en una pizarra.
        Copia solo lo que está escrito. Si un dato no aparece, déjalo vacío: no inventes distancias, \
        repeticiones, pesos ni descansos.
        Agrupa en un bloque los ejercicios que se repiten juntos e indica sus rondas. \
        "8x200m" es un bloque de 8 rondas con una carrera de 200 metros. "3 rondas" se aplica a los ejercicios que van debajo.
        La foto puede venir de una pizarra, una captura o una app, con abreviaturas distintas. Escribe el nombre completo: \
        WB o wallball es wall balls; BBJ, burpee broad jump; FC, farmers carry; SBL, sandbag lunges; KBS, kettlebell swings; \
        T2B, toes to bar; C2B, chest to bar; HSPU, handstand push ups; DU, double unders; DL, peso muerto; RFT, rounds for time.
        Conserva siempre el material en el nombre: DB o mancuerna es "con mancuernas"; KB, "con kettlebell"; BB, "con barra"; \
        SB, "con saco". "10 DB clean" es "clean con mancuernas" con 10 repeticiones.
        Si hay dos números por categoría, como 30/24 cal o 9/6 kg, usa el primero. "24k" junto a un ejercicio de fuerza son kg.
        No repitas los ejercicios de cada ronda. Convierte los kilómetros a metros y los minutos a segundos.
        Formatos: "for time", chipper o rondas normales son rounds. AMRAP lleva su duración en limitSeconds. \
        EMOM lleva la duración total en limitSeconds y el intervalo en workSeconds (60; en E2MOM, 120). \
        Tabata es intervals con 20 de trabajo y 10 de descanso; "30/30 x 10" es intervals con 10 rondas. \
        Un time cap va en limitSeconds del bloque rounds.
        Descanso, descansa, rest, recuperación, rec, R, pausa, off, recovery, "90 s caminando" o "trote suave" entre series son restSeconds. \
        El descanso va en el ejercicio que lo precede; si es "entre rondas", en el último del bloque. En "2x24 kg", el peso es 24.
        """

    private static let options = GenerationOptions(sampling: .greedy)

    #if compiler(>=6.4)
    @available(iOS 27.0, *)
    private static func readWithVision(_ image: CGImage, text: String) async throws -> Workout {
        let session = LanguageModelSession(instructions: instructions)
        let response = try await session.respond(generating: ReadWorkout.self, options: options) {
            "Extrae el entreno de esta foto."
            Attachment(image)
            "Texto reconocido automáticamente, puede tener errores:\n\(text.prefix(2000))"
        }
        return response.content.workout
    }
    #endif

    private static func readWithText(_ text: String) async throws -> Workout {
        let session = LanguageModelSession(instructions: instructions)
        let response = try await session.respond(
            to: "Extrae el entreno de este texto, sacado de una foto:\n\(text.prefix(4000))",
            generating: ReadWorkout.self, options: options)
        return response.content.workout
    }
}

// MARK: Formato que rellena la IA

@Generable
struct ReadWorkout {
    @Guide(description: "Título del entreno si está escrito")
    var name: String?
    var blocks: [ReadBlock]
}

@Generable
enum ReadFormat {
    case rounds, amrap, emom, intervals
}

@Generable
struct ReadBlock {
    @Guide(description: "Título del bloque si está escrito")
    var name: String?
    var format: ReadFormat
    @Guide(description: "Duración del AMRAP, duración total del EMOM o time cap, en segundos")
    var limitSeconds: Int?
    @Guide(description: "Segundos de cada intervalo del EMOM, o de trabajo en Tabata e intervalos")
    var workSeconds: Int?
    @Guide(description: "Segundos de descanso entre intervalos, solo en Tabata e intervalos")
    var pauseSeconds: Int?
    @Guide(description: "true si en cada intervalo del EMOM se hacen todos los ejercicios, false si se alternan")
    var allInEachInterval: Bool
    @Guide(description: "Número de rondas o series, 1 si no se indica")
    var rounds: Int
    var stations: [ReadStation]
}

@Generable
struct ReadStation {
    @Guide(description: "Nombre del ejercicio tal y como está escrito y con su material (DB, KB...), sin números")
    var name: String
    @Guide(description: "Distancia en metros")
    var meters: Double?
    @Guide(description: "Repeticiones, solo si están escritas; vacío en carreras y distancias")
    var reps: Int?
    @Guide(description: "Peso en kg")
    var kilograms: Double?
    @Guide(description: "Calorías")
    var calories: Int?
    @Guide(description: "Duración del ejercicio en segundos")
    var seconds: Int?
    @Guide(description: "Descanso posterior en segundos")
    var restSeconds: Int?
}

extension ReadWorkout {
    var workout: Workout {
        let title = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let blocks = self.blocks.map { block in
            block.block
        }
        return Workout(name: title.isEmpty ? "Entreno" : title, blocks: blocks.filter { !$0.stations.isEmpty })
    }
}

extension ReadBlock {
    var block: Block {
        func positive(_ value: Int?) -> Int? { value.flatMap { $0 > 0 ? $0 : nil } }
        var result = Block(name: name ?? "", rounds: min(max(rounds, 1), 50), stations: stations.map(\.station))
        switch format {
        case .rounds: result.format = .rounds
        case .amrap: result.format = .amrap
        case .emom: result.format = .emom
        case .intervals: result.format = .intervals
        }
        result.limitSeconds = positive(limitSeconds)
        result.workSeconds = positive(workSeconds)
        result.pauseSeconds = pauseSeconds
        result.allInEachInterval = allInEachInterval
        if result.format != .rounds, let last = result.stations.indices.last {
            result.restAfterSeconds = result.stations[last].restSeconds
            for i in result.stations.indices { result.stations[i].restSeconds = nil }
        }
        return result
    }
}

extension ReadStation {
    var station: Station {
        // Un 0 de la IA significa "no aparece".
        let distance = meters.flatMap { $0 > 0 ? $0 : nil }
        // La IA puede copiar la abreviatura; el diccionario le da siempre el mismo nombre.
        let exercise = ExerciseDictionary.canonical(name)
        let kind = name.isEmpty && distance != nil ? .run : exercise.kind
        return Station(kind: kind, name: exercise.name,
                       distanceMeters: distance,
                       // Con distancia, la IA a veces añade "1 repetición", que no significa nada.
                       reps: reps.flatMap { $0 > (distance == nil ? 0 : 1) ? $0 : nil },
                       weightKg: kilograms.flatMap { $0 > 0 ? $0 : nil },
                       calories: calories.flatMap { $0 > 0 ? $0 : nil },
                       targetSeconds: seconds.flatMap { $0 > 0 ? $0 : nil },
                       restSeconds: restSeconds.flatMap { $0 > 0 ? $0 : nil })
    }
}

extension UIImage {
    /// Aplica el giro de la cámara y limita el tamaño.
    func uprightCGImage(maxSide: CGFloat) -> CGImage? {
        let scale = min(1, maxSide / max(size.width, size.height))
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }.cgImage
    }
}
