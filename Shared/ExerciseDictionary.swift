import Foundation

/// Unifica cómo se escribe cada ejercicio: "WB", "wallball" y "balón a la pared" son "Wall balls".
///
/// Para añadir una forma nueva, basta con ponerla en la lista de su ejercicio, en minúsculas y sin tildes.
/// `#` al final de una palabra admite plural ("burpee#" vale para "burpee" y "burpees"), y un espacio
/// admite también guion o nada ("wall ball" vale para "wall-ball" y "wallball").
enum ExerciseDictionary {
    struct Exercise: Sendable {
        let name: String
        let kind: StationKind
        let forms: [String]

        init(_ name: String, _ kind: StationKind = .other, _ forms: String...) {
            self.name = name
            self.kind = kind
            self.forms = forms
        }
    }

    /// El orden importa: lo específico va antes que lo general ("burpee broad jump" antes que "burpee").
    static let exercises: [Exercise] = [
        // Estaciones de Hyrox
        Exercise("Burpee broad jump", .burpeeBroadJump, "burpee# broad jump#", "burpee# broad", "broad jump# burpee#", "broad burpee#", "bbj#", "burpee# bj", "burpee# con salto largo", "burpee# salto largo", "burpee# con salto horizontal", "burpee# con salto", "salto# burpee#", "salto# de burpee#", "burpee# de longitud", "burpee# broad jump# paso#", "burpee# largo#", "burpee# en longitud", "burpee# saltando", "burpee# con avance", "bb jump#"),
        Exercise("Sled pull", .sledPull, "sled pull#", "pull sled", "sledpull", "arrastre# de trineo", "arrastre# trineo", "arrastrar trineo", "arrastrar el trineo", "trineo arrastre", "trineo arrastrar", "tiro de trineo", "tirar trineo", "tirar del trineo", "tirar de trineo", "trineo tirar", "trineo tiron", "trineo pull", "jalar trineo", "rope pull#", "s pull", "sled drag#", "sled row#", "arrastre# del trineo", "arrastre# con cuerda", "tiron# de trineo", "traccion de trineo", "jalon# de trineo", "jalar el trineo"),
        Exercise("Empuje de disco", .other, "plate push#", "empuje# de disco#", "empuje# disco#"),
        Exercise("Sled push", .sledPush, "sled push#", "push sled", "sledpush", "empuje# de trineo", "empuje# trineo", "empujar trineo", "empujar el trineo", "trineo empuje", "trineo empujar", "trineo push", "prowler push", "prowler", "s push", "sled#", "trineo#", "speed sled push#", "empuje# del trineo", "empujon# de trineo", "empujando trineo"),
        Exercise("Wall balls", .wallBalls, "wall ball# shot#", "wall ball#", "wal ball#", "wall bal#", "w ball#", "wb#", "wbs", "w b", "balon# a la pared", "balon# a pared", "balon# contra la pared", "balon# pared", "lanzamiento# de balon a la pared", "lanzamiento# de balon", "lanzamiento# balon", "lanzamiento# a pared", "pelota# de pared", "pelota# a la pared", "pelota# pared", "medball shot#", "med ball shot#", "wall ball# squat#", "wall ball# throw#", "wallbal#", "tiro# a la pared", "tiro# a pared", "tiro# de balon", "balon# medicinal# a la pared", "balon# medicinal#", "bola# a la pared", "bola# de pared", "lanzamiento# de balon medicinal a la pared", "lanzamiento# de balon medicinal", "lanzamiento# de pelota", "lanzamiento# a la pared"),
        Exercise("SkiErg", .skiErg, "ski erg", "ski ergo", "ski ergometro", "esqui erg", "esqui ergometro", "esqui de fondo", "ski", "esqui", "skier", "c2 ski", "ski machine", "maquina de esqui", "esqui indoor", "ergometro de esqui", "remo de esqui"),
        Exercise("Farmers carry", .farmersCarry, "farmer# carry", "farmer# carries", "farmer s carry", "farmer's carry", "farmers' carry", "farmer# walk#", "farmer's walk#", "farmer# hold", "farmer#", "farmer's", "paseo# del granjero", "paseo# de granjero", "paseo# granjero", "caminata# del granjero", "caminata# de granjero", "caminata granjero", "marcha del granjero", "granjero#", "fc", "farmer# walk# with kettlebell#", "farm carry", "kb farmer# carry", "caminata# granjera", "camino del granjero", "transporte del granjero", "acarreo de granjero", "acarreo del granjero", "carga del granjero", "marcha granjero", "paseo# granjera", "farmers"),
        Exercise("Zancadas con saco", .lunges, "sandbag walking lunge#", "sandbag lunge#", "sand bag lunge#", "sb lunge#", "sbl#", "lunge# with sandbag", "lunge# con saco de arena", "lunge# con saco", "lunge# saco", "zancada# con saco# de arena", "zancada# con saco#", "zancada# saco", "estocada# con saco# de arena", "estocada# con saco#", "desplante# con saco", "sandbag walking lunge# step#", "sandbag lunge# step#", "lunge# sandbag", "lunge# sb", "zancada# con sandbag", "zancada# sandbag", "paso# con saco", "zancada# con saco# al hombro", "zancada# caminando con saco#", "embestida# con saco# de arena", "embestida# con saco#"),
        Exercise("Split squat búlgaro", .other, "bulgarian split squat#", "bulgarian lunge#", "bulgarian#", "bulgara#", "zancada# bulgara#", "sentadilla# bulgara#", "split squat#"),
        Exercise("Lunge jumps", .other, "jumping lunge#", "lunge jump#", "zancada# con salto#", "zancada# saltando"),
        Exercise("Zancadas", .lunges, "walking lunge#", "lunge#", "zancada# caminando", "zancada# andando", "zancada#", "estocada#", "desplante#", "wl", "walking lunge# step#", "lunge# step#", "reverse lunge#", "forward lunge#", "zancada# atras", "zancada# alternas", "embestida#"),
        // Remos de fuerza: antes que el remo ergómetro
        Exercise("Remo con barra", .other, "bent over row#", "barbell row#", "bb row#", "pendlay row#", "remo# con barra", "remo# barra", "remo# pendlay", "remo# con la barra", "bent over barbell row#"),
        Exercise("Renegade row", .other, "renegade row#", "remo# renegado#", "remo# renegade", "dumbbell renegade row#", "db renegade row#"),
        Exercise("Remo con mancuerna", .other, "dumbbell row#", "db row#", "gorilla row#", "kb row#", "kettlebell row#", "remo# con mancuerna#", "remo# mancuerna#", "remo# con kb", "remo# con kettlebell", "bent over dumbbell row#", "dumbbell bent over row#", "single arm db row#", "single arm dumbbell row#", "single arm row#", "remo# a una mano", "remo# unilateral#"),
        Exercise("Remo en anillas", .other, "ring row#", "trx row#", "remo# en anilla#", "remo# en trx", "remo# invertido#", "body row#", "australian pull up#"),
        Exercise("Remo al mentón", .other, "upright row#", "remo# al menton"),
        Exercise("BikeErg", .bike, "bike erg", "bici erg", "c2 bike", "bicicleta erg", "bicierg"),
        Exercise("Remo", .row, "row erg", "rowing machine", "rowing", "rower", "row#", "concept 2", "remo ergometro", "remoergometro", "remo erg", "remo#", "remar", "c2 row#", "c2 rower", "row machine", "indoor row#", "maquina de remo", "remadora", "c2"),
        Exercise("Assault bike", .bike, "assault air bike", "assault bike", "air bike", "fan bike", "ass bike", "assault", "air assault", "ab", "rogue bike"),
        Exercise("Echo bike", .bike, "echo bike", "echo"),
        Exercise("Bici", .bike, "bike#", "bici#", "bicicleta#", "cycling", "ciclo", "spinning", "spin bike", "stationary bike", "bici estatica", "bicicleta estatica", "pedalear"),
        Exercise("Rodaje", .run, "rodaje#", "carrera continua lenta", "carrera continua media", "carrera continua rapida", "carrera continua", "ccl", "ccm", "ccr", "cc", "long run"),
        Exercise("Cuestas", .run, "cuesta#", "hill sprint#", "hill repeat#", "hill#"),
        Exercise("Rectas", .run, "recta#", "stride#", "progresivo#", "progresion", "progresiones"),
        Exercise("Fartlek", .run, "fartlek", "fartleck"),
        Exercise("Tempo run", .run, "tempo run#", "tempo", "threshold run#"),
        Exercise("Sprint", .run, "sprint#", "esprint#", "tirada#"),
        Exercise("Carrera", .run, "run#", "running", "carrera#", "carr", "correr", "corriendo", "corre", "trote", "trotar", "jog", "jogging", "treadmill", "cinta", "shuttle run#", "treadmill run#", "outdoor run#", "easy run", "correr en cinta", "carrera en cinta", "corred", "running lap#", "lap#"),
        // Burpees
        Exercise("Burpee box jump over", .other, "burpee# box jump over#", "burpee# box jump#", "bbjo#", "burpee# al cajon", "burpee# con salto al cajon", "burpee# cajon", "burpee# box step over#", "burpee# step over#"),
        Exercise("Burpees over bar", .other, "burpee# over the bar", "burpee# over bar", "bar facing burpee#", "lateral burpee# over bar", "burpee# sobre la barra", "burpee# sobre barra", "bob", "over the bar burpee#", "burpee# over the rower", "burpee# over rower", "burpee# over dumbbell#", "burpee# over db#", "lateral burpee#"),
        Exercise("Burpees a barra", .other, "burpee# pull up#", "burpee# to bar", "burpee# a barra", "burpee# con dominada"),
        Exercise("Burpees", .other, "burpee#", "burpe#", "burpi#", "burpy#"),
        // Gimnásticos
        Exercise("Handstand push ups", .other, "handstand push up#", "hand stand push up#", "hspu#", "flexion# haciendo el pino", "flexion# en pino", "flexiones en pino"),
        Exercise("Chest to bar", .other, "chest to bar pull up#", "chest to bar", "c2b", "ctb", "pecho a barra"),
        Exercise("Toes to bar", .other, "toe# to bar", "t2b", "ttb", "pies a barra", "pies a la barra", "puntas a barra", "toe# to ring#", "t2r", "ttr", "puntas a la barra"),
        Exercise("Knees to elbows", .other, "knee# to elbow#", "k2e", "kte", "rodillas a codos"),
        Exercise("Leg raises", .other, "leg raise#", "elevacion# de pierna#"),
        Exercise("Knee raises", .other, "hanging knee raise#", "knee raise#", "hkr", "rodillas al pecho", "elevacion# de rodillas"),
        Exercise("Bar muscle ups", .other, "bar muscle up#", "bmu#"),
        Exercise("Ring muscle ups", .other, "ring muscle up#", "rmu#"),
        Exercise("Muscle ups", .other, "muscle up#", "mu", "muscleup#"),
        Exercise("Pull ups", .other, "pull up#", "dominada#", "chin up#", "kipping pull up#", "strict pull up#", "assisted pull up#", "weighted pull up#"),
        Exercise("Push ups", .other, "hand release push up#", "push up#", "press up#", "hrpu#", "flexion", "flexiones", "lagartija#", "flexiones de brazo#", "flexiones de pecho", "fondos de pecho"),
        Exercise("Ring dips", .other, "ring dip#", "fondo# en anilla#"),
        Exercise("Fondos", .other, "dip#", "fondo#"),
        Exercise("Sit ups", .other, "ghd sit up#", "sit up#", "abmat sit up#", "abmat#", "abdominal", "abdominales", "abs", "butterfly sit up#", "encogimiento#", "crunch", "crunches"),
        Exercise("Jack knives", .other, "jack knives", "jack knife", "navaja#"),
        Exercise("V-ups", .other, "v up#"),
        Exercise("Plancha", .other, "plank#", "plancha#"),
        Exercise("Hollow", .other, "hollow rock#", "hollow hold#", "hollow", "hollow body rock#", "hollow body hold#", "hollow body"),
        Exercise("Mountain climbers", .other, "mountain climber#", "escalador", "escaladores"),
        Exercise("Rope climb", .other, "rope climb#", "subida# de cuerda", "subida# a la cuerda", "trepa# de cuerda", "trepa#"),
        Exercise("Wall walks", .other, "wall walk#"),
        Exercise("Pistols", .other, "pistol squat#", "pistol#", "sentadilla# a una pierna"),
        // Comba y saltos
        Exercise("Double unders", .other, "double under#", "du", "dus", "salto# doble#", "doble# de comba", "dobles comba", "comba doble"),
        Exercise("Comba", .other, "single under#", "comba", "jump rope", "saltos de comba", "saltos simples", "su", "skipping rope", "saltar a la comba", "saltos a la comba"),
        Exercise("Box jump overs", .other, "box jump over#", "bjo#"),
        Exercise("Box jumps", .other, "box jump#", "bxj", "salto# al cajon", "salto# a cajon", "salto# cajon"),
        Exercise("Step ups", .other, "box step up#", "step up#", "step over#", "subida# al cajon", "subida# a cajon", "box step over#", "subida# a banco", "subida# al banco"),
        Exercise("Jumping jacks", .other, "jumping jack#"),
        // Pesas
        Exercise("KB swings", .other, "american kettlebell swing#", "russian kettlebell swing#", "kettlebell swing#", "kettle bell swing#", "american swing#", "russian swing#", "kb swing#", "kbs", "akbs", "rkbs", "swing#", "balanceo# con kettlebell", "balanceo# kettlebell", "balanceo# de kettlebell", "balanceo# ruso#", "balanceo# con pesa rusa"),
        Exercise("Thrusters", .other, "thruster#", "truster#", "thuster#", "squat and press", "dumbbell squat and press"),
        Exercise("Devil press", .other, "devil# press", "devil#", "devil's press"),
        Exercise("Man makers", .other, "man maker#"),
        Exercise("Clean and jerk", .other, "clean and jerk#", "clean & jerk#", "clean n jerk", "c&j", "cnj", "dos tiempos"),
        Exercise("Cluster", .other, "cluster#"),
        Exercise("Hang power clean", .other, "hang power clean#", "hpc"),
        Exercise("Power clean", .other, "power clean#", "cargada# de potencia", "pc"),
        Exercise("Clean", .other, "squat clean#", "hang clean#", "clean#", "cargada#", "hc", "sc", "cln"),
        Exercise("Power snatch", .other, "power snatch#", "hang power snatch#", "hps", "psn"),
        Exercise("Snatch", .other, "snatch#", "snatches", "arrancada#", "sn"),
        Exercise("Sumo deadlift high pull", .other, "sumo deadlift high pull#", "sdhp"),
        Exercise("Peso muerto rumano", .other, "romanian deadlift#", "rdl#", "peso muerto rumano", "kb romanian deadlift#", "rdl# con mancuernas"),
        Exercise("Peso muerto", .other, "deadlift#", "dead lift#", "dl", "peso muerto", "pesos muertos"),
        Exercise("Front squat", .other, "front squat#", "sentadilla# frontal#", "front rack squat#", "fs"),
        Exercise("Back squat", .other, "back squat#", "sentadilla# trasera#", "bs"),
        Exercise("Overhead squat", .other, "overhead squat#", "ohs", "sentadilla# overhead"),
        Exercise("Goblet squat", .other, "goblet squat#", "goblet#", "sentadilla# goblet"),
        Exercise("Jump squats", .other, "jump squat#", "squat jump#", "jumping squat#", "sentadilla# con salto", "sentadilla# saltando", "salto# en sentadilla"),
        Exercise("Sandbag squats", .other, "sandbag squat#", "sentadilla# con saco#"),
        Exercise("Wall sit", .other, "wall sit#", "silla en pared", "sentadilla isometrica"),
        Exercise("Sentadillas", .other, "air squat#", "squat#", "sentadilla# al aire", "sentadilla# libre#", "sentadilla#"),
        Exercise("Push press", .other, "push press", "push jerk#", "pp", "pj"),
        Exercise("Press de hombro", .other, "shoulder to overhead", "s2oh", "sto", "strict press", "shoulder press", "overhead press", "ohp", "press militar", "press de hombro#", "press hombro#", "military press", "hombro press"),
        Exercise("Press de banca", .other, "bench press", "press de banca", "press banca", "banca", "bp", "db bench press"),
        Exercise("Turkish get up", .other, "turkish get up#", "tgu", "levantamiento turco"),
        Exercise("Overhead carry", .other, "overhead carry", "overhead walk", "paseo# overhead"),
        Exercise("Sandbag carry", .other, "sandbag carry", "sandbag clean#", "sandbag over shoulder", "carga de saco"),
        Exercise("Hip thrust", .other, "hip thrust#", "puente# de gluteo#", "glute bridge#", "elevacion# de cadera"),
        Exercise("Curl de bíceps", .other, "bicep# curl#", "curl# de biceps", "curl# biceps", "curl#"),
        Exercise("Suitcase carry", .other, "suitcase carry", "suitcase walk", "paseo# maleta"),
        Exercise("Front rack carry", .other, "front rack carry", "front carry", "bear hug carry"),
        Exercise("Bear crawl", .other, "bear crawl#", "bear walk#", "paso# de oso", "marcha del oso", "andar del oso"),
        Exercise("Dead hang", .other, "dead hang#", "colgado#", "suspension en barra"),
        Exercise("Ball slams", .other, "ball slam#", "slam ball#", "med ball slam#", "slam#"),
        Exercise("Battle ropes", .other, "battle rope#", "cuerda# de batalla", "ondas de cuerda"),
        Exercise("Tire flips", .other, "tire flip#", "volteo# de rueda"),
        Exercise("Sandbag to shoulder", .other, "sandbag to shoulder", "saco# al hombro"),
        Exercise("Russian twists", .other, "russian twist#", "giro# ruso#"),
        Exercise("Superman", .other, "superman#", "supermans"),
        Exercise("Dead bug", .other, "dead bug#"),
        Exercise("Good mornings", .other, "good morning#", "buenos dias"),
        Exercise("Face pulls", .other, "face pull#"),
        Exercise("Inchworms", .other, "inch worm#"),
        Exercise("Skipping", .other, "skipping", "high knee#", "rodillas arriba"),
        Exercise("Broad jumps", .other, "broad jump#", "salto# de longitud", "salto# horizontal#", "salto# largo#"),
        Exercise("Calf raises", .other, "calf raise#", "elevacion# de talon#", "gemelo#")
    ]

    /// Palabras para el reconocimiento de texto de las fotos.
    static var customWords: [String] {
        exercises.map(\.name) + ["AMRAP", "EMOM", "E2MOM", "RFT", "Tabata", "Hyrox", "WB", "BBJ", "KBS", "T2B", "C2B", "HSPU", "DU", "wallball", "farmers", "sandbag", "lunges"]
    }

    private struct Compiled: @unchecked Sendable {
        let exercise: Exercise
        let regex: NSRegularExpression
    }

    private static let compiled: [Compiled] = exercises.compactMap { exercise in
        // Las formas largas primero para que cubran todo el nombre.
        let forms = exercise.forms.sorted { $0.count > $1.count }.map { form in
            NSRegularExpression.escapedPattern(for: form)
                .replacingOccurrences(of: "\\#", with: "#")
                .replacingOccurrences(of: "#", with: "(?:e?s)?")
                .replacingOccurrences(of: "\\ ", with: " ")
                .replacingOccurrences(of: " ", with: form.count > 4 ? #"[\s\-]*"# : #"[\s\-/.]+"#)
        }
        // Sin letras pegadas a los lados, pero sí números: "10wb".
        guard let regex = try? NSRegularExpression(pattern: "(?<![a-z])(?:" + forms.joined(separator: "|") + ")(?![a-z])") else { return nil }
        return Compiled(exercise: exercise, regex: regex)
    }

    /// Busca un ejercicio en un texto en minúsculas y sin tildes.
    static func find(in text: String) -> (exercise: Exercise, range: Range<String.Index>)? {
        let all = NSRange(text.startIndex..., in: text)
        for item in compiled {
            if let match = item.regex.firstMatch(in: text, range: all), let range = Range(match.range, in: text) {
                return (item.exercise, range)
            }
        }
        return nil
    }

    /// Para nombres con alguna letra mal leída o mal escrita: "wal bals", "burpeees", "trusthers".
    static func closest(to text: String) -> Exercise? {
        let target = letters(text)
        guard target.count >= 5 else { return nil }
        let limit = target.count >= 8 ? 2 : 1
        var best: (exercise: Exercise, distance: Int)?
        for exercise in exercises {
            for form in exercise.forms {
                let base = form.replacingOccurrences(of: "#", with: "")
                for candidate in [letters(base), letters(base) + "s"] where candidate.count >= 5 && abs(candidate.count - target.count) <= limit {
                    let d = distance(target, candidate)
                    if d <= limit, d < best?.distance ?? .max { best = (exercise, d) }
                }
            }
        }
        return best?.exercise
    }

    /// Nombre unificado de un texto que ya es solo el nombre, como el que devuelve la IA.
    static func canonical(_ name: String) -> (name: String, kind: StationKind) {
        let text = fold(name).trimmingCharacters(in: .whitespacesAndNewlines)
        if let found = find(in: text) {
            let rest = (text[..<found.range.lowerBound] + " " + text[found.range.upperBound...])
                .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
            return (rest.isEmpty ? found.exercise.name : "\(found.exercise.name) \(rest)", found.exercise.kind)
        }
        if let close = closest(to: text) { return (close.name, close.kind) }
        return (name, .other)
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES")).lowercased()
    }

    private static func letters(_ text: String) -> [Character] { text.filter(\.isLetter).map { $0 } }

    /// Distancia de edición: letras que hay que cambiar, quitar o añadir.
    private static func distance(_ a: [Character], _ b: [Character]) -> Int {
        var row = Array(0...b.count)
        for i in 1...a.count {
            var previous = row[0]
            row[0] = i
            for j in 1...b.count {
                let current = row[j]
                row[j] = min(row[j] + 1, row[j - 1] + 1, previous + (a[i - 1] == b[j - 1] ? 0 : 1))
                previous = current
            }
        }
        return row[b.count]
    }
}
