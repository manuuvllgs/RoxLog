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
        // Variantes y ejercicios de sala. Van antes porque su nombre contiene el de otros más generales.
        Exercise("Burpee box jump over", .other, "burpee# box jump over#", "burpee# box jump#", "bbjo#", "burpee# al cajon", "burpee# con salto al cajon", "burpee# cajon", "burpee# box step over#", "burpee# step over#"),
        Exercise("Burpees over bar", .other, "burpee# over the bar", "burpee# over bar", "bar facing burpee#", "lateral burpee# over bar", "burpee# sobre la barra", "burpee# sobre barra", "bob", "over the bar burpee#", "burpee# over the rower", "burpee# over rower", "burpee# over dumbbell#", "burpee# over db#", "lateral burpee#"),
        Exercise("Plancha lateral", .other, "side plank#", "plancha# lateral#"),
        Exercise("Plank to push up", .other, "plank to push up#", "plank up#", "up down#", "plancha# a flexion#", "plancha# a flexiones"),
        Exercise("Crunch bicicleta", .other, "bicycle crunch", "bicycle crunches", "crunch bicicleta", "crunches bicicleta", "abdominales bicicleta", "abdominal bicicleta"),
        Exercise("Patadas de aleteo", .other, "flutter kick#", "patada# de aleteo", "aleteo#", "tijeras de piernas", "scissor kick#"),
        Exercise("Toques de hombro", .other, "shoulder tap#", "toque# de hombro#"),
        Exercise("Bird dog", .other, "bird dog#", "perro pajaro"),
        Exercise("Rueda abdominal", .other, "ab wheel", "ab wheel rollout#", "ab rollout#", "rueda# abdominal#", "rollout#"),
        Exercise("Pallof press", .other, "pallof press", "pallof", "press pallof"),
        Exercise("Leñador", .other, "woodchopper#", "wood chopper#", "wood chop#", "woodchop#", "leñador", "lenador", "lenadores"),
        Exercise("Reverse hyper", .other, "reverse hyper#", "reverse hyperextension#", "hiperextension# inversa#", "hiperextensiones inversas"),
        Exercise("Hiperextensiones", .other, "back extension#", "hyperextension#", "hiperextension", "hiperextensiones", "extension# lumbar#", "lumbares", "extension# de espalda"),
        Exercise("GHD raise", .other, "glute ham raise#", "ghd raise#", "ghr"),
        Exercise("Hang clean", .other, "hang clean#", "hang squat clean#", "cargada# colgante#", "cargada# desde colgado", "hc"),
        Exercise("Squat clean", .other, "squat clean#", "cargada# en sentadilla", "sc"),
        Exercise("Hang power snatch", .other, "hang power snatch#", "hps"),
        Exercise("Hang snatch", .other, "hang snatch", "hang snatches", "hang squat snatch", "arrancada# colgante#"),
        Exercise("Squat snatch", .other, "squat snatch", "squat snatches", "arrancada# en sentadilla"),
        Exercise("Clean pull", .other, "clean pull#", "tiron# de cargada"),
        Exercise("Snatch pull", .other, "snatch pull#", "tiron# de arrancada"),
        Exercise("Muscle clean", .other, "muscle clean#"),
        Exercise("Muscle snatch", .other, "muscle snatch", "muscle snatches"),
        Exercise("Snatch balance", .other, "snatch balance#"),
        Exercise("Sentadilla zercher", .other, "zercher squat#", "zercher#", "sentadilla# zercher"),
        Exercise("Sentadilla cosaca", .other, "cossack squat#", "cossack#", "sentadilla# cosaca#", "sentadilla# lateral#"),
        Exercise("Sentadilla sissy", .other, "sissy squat#", "sentadilla# sissy"),
        Exercise("Sentadilla al cajón", .other, "box squat#", "sentadilla# al cajon", "sentadilla# a cajon"),
        Exercise("Sentadilla hack", .other, "hack squat#", "sentadilla# hack", "jaca"),
        Exercise("Sentadilla sumo", .other, "sumo squat#", "sentadilla# sumo"),
        Exercise("Thruster con balón", .other, "med ball thruster#", "medball thruster#"),
        Exercise("Zancadas overhead", .lunges, "overhead lunge#", "overhead walking lunge#", "oh lunge#", "zancada# overhead", "zancada# por encima de la cabeza", "zancada# sobre la cabeza"),
        Exercise("Zancadas laterales", .lunges, "lateral lunge#", "side lunge#", "zancada# lateral#"),
        Exercise("Zancadas hacia atrás", .lunges, "reverse lunge#", "zancada# hacia atras", "zancada# atras", "zancada# inversa#"),
        Exercise("Zancadas front rack", .lunges, "front rack lunge#", "front rack walking lunge#", "zancada# front rack", "zancada# en front rack"),
        Exercise("Prensa de piernas", .other, "leg press", "prensa# de pierna#", "prensa"),
        Exercise("Extensión de cuádriceps", .other, "leg extension#", "quad extension#", "extension# de cuadriceps", "extensiones de cuadriceps", "extension# de pierna#", "extensiones de pierna#"),
        Exercise("Curl nórdico", .other, "nordic curl#", "nordic hamstring curl#", "nordic#", "curl# nordico#"),
        Exercise("Curl femoral", .other, "leg curl#", "hamstring curl#", "curl# femoral#", "curl# de femoral", "femoral tumbado"),
        Exercise("Abducción de cadera", .other, "hip abduction#", "abduccion de cadera", "abductor", "abductores", "monster walk#", "banded walk#"),
        Exercise("Aducción de cadera", .other, "hip adduction#", "aduccion de cadera", "aductor", "aductores"),
        Exercise("Patada de glúteo", .other, "glute kickback#", "kickback# de gluteo", "donkey kick#", "patada# de gluteo#"),
        Exercise("Z press", .other, "z press", "press z"),
        Exercise("Press Arnold", .other, "arnold press", "press arnold"),
        Exercise("Press landmine", .other, "landmine press", "press landmine"),
        Exercise("Press en suelo", .other, "floor press", "press en suelo", "press en el suelo"),
        Exercise("Press inclinado", .other, "incline bench press", "incline press", "incline dumbbell press", "press inclinado", "press banca inclinado", "press de banca inclinado"),
        Exercise("Press declinado", .other, "decline bench press", "decline press", "press declinado"),
        Exercise("Band pull apart", .other, "band pull apart#", "pull apart#"),
        Exercise("Aperturas", .other, "chest fly", "chest flys", "chest flies", "dumbbell fly", "dumbbell flies", "pec deck", "apertura", "aperturas", "aperturas de pecho", "cruce# de polea#", "cable crossover#"),
        Exercise("Elevaciones laterales", .other, "lateral raise#", "side raise#", "elevacion# lateral#", "elevaciones laterales", "vuelos laterales"),
        Exercise("Elevaciones frontales", .other, "front raise#", "elevacion# frontal#", "elevaciones frontales"),
        Exercise("Pájaros", .other, "rear delt fly", "rear delt flies", "reverse fly", "reverse flies", "pajaros", "deltoides posterior"),
        Exercise("Extensión de tríceps", .other, "triceps extension#", "tricep extension#", "triceps pushdown#", "tricep pushdown#", "pushdown#", "extension# de triceps", "extensiones de triceps", "triceps en polea"),
        Exercise("Press francés", .other, "skull crusher#", "skullcrusher#", "press frances", "french press"),
        Exercise("Patada de tríceps", .other, "triceps kickback#", "tricep kickback#", "patada# de triceps"),
        Exercise("Curl martillo", .other, "hammer curl#", "curl# martillo", "curl# de martillo"),
        Exercise("Jalón al pecho", .other, "lat pulldown#", "lat pull down#", "pulldown#", "jalon# al pecho", "jalones al pecho", "jalon# dorsal"),
        Exercise("Remo en polea", .other, "cable row#", "seated cable row#", "seated row#", "remo# en polea", "remo# sentado", "remo# polea baja", "gironda"),
        Exercise("Remo en T", .other, "t bar row#", "tbar row#", "remo# en t", "remo# en punta"),
        Exercise("Pullover", .other, "pullover#", "pull over#"),
        Exercise("Encogimientos de hombros", .other, "shrug#", "shoulder shrug#", "encogimiento# de hombro#", "encogimiento# de trapecio#"),
        Exercise("Fondos en banco", .other, "bench dip#", "box dip#", "fondo# en banco", "fondo# en cajon"),
        Exercise("Flexiones diamante", .other, "diamond push up#", "flexion# diamante", "flexiones diamante"),
        Exercise("Flexiones pike", .other, "pike push up#", "flexion# pike", "flexiones pike"),
        Exercise("Hand release push ups", .other, "hand release push up#", "hrpu#", "flexiones con manos despegadas", "flexiones soltando manos"),
        Exercise("Yoke carry", .other, "yoke carry", "yoke walk", "yoke", "yugo"),
        Exercise("D-ball al hombro", .other, "d ball over shoulder", "d ball to shoulder", "dball over shoulder", "d ball#", "dball#", "atlas stone#", "piedra# de atlas"),
        Exercise("Bear hug carry", .other, "bear hug carry", "bear hug", "abrazo del oso"),
        Exercise("Farmers hold", .other, "farmer# hold#", "farmer's hold"),
        Exercise("Halo", .other, "kb halo#", "halo#"),
        Exercise("Windmill", .other, "windmill#", "molino#"),
        Exercise("KB high pull", .other, "kb high pull#", "kettlebell high pull#"),
        Exercise("Around the world", .other, "around the world", "vuelta# al mundo"),
        Exercise("Lanzamientos rotacionales", .other, "rotational throw#", "rotational med ball throw#", "med ball rotational throw#", "medball rotational throw#", "lanzamiento# rotacional", "lanzamientos rotacionales"),
        Exercise("Pase de pecho", .other, "chest pass", "chest passes", "med ball chest pass", "medball chest pass", "pase# de pecho"),
        Exercise("Salto al cajón lateral", .other, "lateral box jump#", "salto# lateral al cajon", "salto# al cajon lateral"),
        Exercise("Saltos laterales", .other, "lateral jump#", "lateral hop#", "salto# lateral#", "saltos laterales"),
        Exercise("Saltos de patinador", .other, "skater jump#", "skater hop#", "skater#", "salto# de patinador", "patinadores"),
        Exercise("Saltos con rodillas al pecho", .other, "tuck jump#", "salto# con rodillas al pecho", "salto# agrupado#"),
        Exercise("Salto en profundidad", .other, "depth jump#", "drop jump#", "salto# en profundidad"),
        Exercise("Pogo jumps", .other, "pogo jump#", "pogo#"),
        Exercise("Sprawls", .other, "sprawl#"),
        Exercise("Bear plank", .other, "bear plank#", "plancha# del oso"),
        Exercise("Copenhagen plank", .other, "copenhagen plank#", "plancha# copenhague"),
        Exercise("L-sit", .other, "l sit#"),
        Exercise("Handstand push ups", .other, "handstand push up#", "hand stand push up#", "hspu#", "flexion# haciendo el pino", "flexion# en pino", "flexiones en pino"),
        Exercise("Pino", .other, "handstand hold#", "handstand walk#", "handstand", "hacer el pino", "caminar haciendo el pino", "pino"),
        Exercise("Turkish sit up", .other, "turkish sit up#"),
        Exercise("Toques de talón", .other, "heel touch", "heel touches", "toques de talon"),
        Exercise("Toe touches", .other, "toe touch", "toe touches", "toques de pies"),
        // Estaciones de Hyrox
        Exercise("Burpee broad jump", .burpeeBroadJump, "burpee# broad jump#", "burpee# broad", "broad jump# burpee#", "broad burpee#", "bbj#", "burpee# bj", "burpee# con salto largo", "burpee# salto largo", "burpee# con salto horizontal", "burpee# con salto", "salto# burpee#", "salto# de burpee#", "burpee# de longitud", "burpee# broad jump# paso#", "burpee# largo#", "burpee# en longitud", "burpee# saltando", "burpee# con avance", "bb jump#"),
        Exercise("Sled pull", .sledPull, "sled pull#", "pull sled", "sledpull", "arrastre# de trineo", "arrastre# trineo", "arrastrar trineo", "arrastrar el trineo", "trineo arrastre", "trineo arrastrar", "tiro de trineo", "tirar trineo", "tirar del trineo", "tirar de trineo", "trineo tirar", "trineo tiron", "trineo pull", "jalar trineo", "rope pull#", "s pull", "sled drag#", "sled row#", "arrastre# del trineo", "arrastre# con cuerda", "tiron# de trineo", "traccion de trineo", "jalon# de trineo", "jalar el trineo"),
        Exercise("Empuje de disco", .other, "plate push#", "empuje# de disco#", "empuje# disco#"),
        Exercise("Sled push", .sledPush, "sled push#", "push sled", "sledpush", "empuje# de trineo", "empuje# trineo", "empujar trineo", "empujar el trineo", "trineo empuje", "trineo empujar", "trineo push", "prowler push", "prowler", "s push", "sled#", "trineo#", "speed sled push#", "empuje# del trineo", "empujon# de trineo", "empujando trineo"),
        Exercise("Wall balls", .wallBalls, "wall ball# shot#", "wall ball#", "wal ball#", "wall bal#", "w ball#", "wb#", "wbs", "w b", "balon# a la pared", "balon# a pared", "balon# contra la pared", "balon# pared", "lanzamiento# de balon a la pared", "lanzamiento# de balon", "lanzamiento# balon", "lanzamiento# a pared", "pelota# de pared", "pelota# a la pared", "pelota# pared", "medball shot#", "med ball shot#", "wall ball# squat#", "wall ball# throw#", "wallbal#", "tiro# a la pared", "tiro# a pared", "tiro# de balon", "balon# medicinal# a la pared", "balon# medicinal#", "bola# a la pared", "bola# de pared", "lanzamiento# de balon medicinal a la pared", "lanzamiento# de balon medicinal", "lanzamiento# de pelota", "lanzamiento# a la pared"),
        Exercise("SkiErg", .skiErg, "ski erg", "ski ergo", "ski ergometro", "esqui erg", "esqui ergometro", "esqui de fondo", "ski", "esqui", "skier", "c2 ski", "ski machine", "maquina de esqui", "esqui indoor", "ergometro de esqui", "remo de esqui"),
        Exercise("Farmers carry", .farmersCarry, "farmer# carry", "farmer# carries", "farmer s carry", "farmer's carry", "farmers' carry", "farmer# walk#", "farmer's walk#", "farmer#", "farmer's", "paseo# del granjero", "paseo# de granjero", "paseo# granjero", "caminata# del granjero", "caminata# de granjero", "caminata granjero", "marcha del granjero", "granjero#", "fc", "farmer# walk# with kettlebell#", "farm carry", "kb farmer# carry", "caminata# granjera", "camino del granjero", "transporte del granjero", "acarreo de granjero", "acarreo del granjero", "carga del granjero", "marcha granjero", "paseo# granjera", "farmers"),
        Exercise("Zancadas con saco", .lunges, "sandbag walking lunge#", "sandbag lunge#", "sand bag lunge#", "sb lunge#", "sbl#", "lunge# with sandbag", "lunge# con saco de arena", "lunge# con saco", "lunge# saco", "zancada# con saco# de arena", "zancada# con saco#", "zancada# saco", "estocada# con saco# de arena", "estocada# con saco#", "desplante# con saco", "sandbag walking lunge# step#", "sandbag lunge# step#", "lunge# sandbag", "lunge# sb", "zancada# con sandbag", "zancada# sandbag", "paso# con saco", "zancada# con saco# al hombro", "zancada# caminando con saco#", "embestida# con saco# de arena", "embestida# con saco#"),
        Exercise("Split squat búlgaro", .other, "split squat# bulgaro#", "split squat# bulgara#", "bulgarian split squat#", "bulgarian lunge#", "bulgarian#", "bulgara#", "zancada# bulgara#", "sentadilla# bulgara#", "split squat#"),
        Exercise("Zancadas con salto", .other, "jumping lunge#", "lunge jump#", "zancada# con salto#", "zancada# saltando"),
        Exercise("Zancadas", .lunges, "walking lunge#", "lunge#", "zancada# caminando", "zancada# andando", "zancada#", "estocada#", "desplante#", "wl", "walking lunge# step#", "lunge# step#", "forward lunge#", "zancada# alternas", "embestida#"),
        // Remos de fuerza: antes que el remo ergómetro
        Exercise("Remo con mancuerna", .other, "dumbbell row#", "db row#", "gorilla row#", "kb row#", "kettlebell row#", "remo# con mancuerna#", "remo# mancuerna#", "remo# con kb", "remo# con kettlebell", "bent over dumbbell row#", "dumbbell bent over row#", "single arm db row#", "single arm dumbbell row#", "single arm row#", "remo# a una mano", "remo# unilateral#"),
        Exercise("Remo con barra", .other, "bent over row#", "barbell row#", "bb row#", "pendlay row#", "remo# con barra", "remo# barra", "remo# pendlay", "remo# con la barra", "bent over barbell row#"),
        Exercise("Renegade row", .other, "renegade row#", "remo# renegado#", "remo# renegade", "dumbbell renegade row#", "db renegade row#"),
        Exercise("Remo en anillas", .other, "ring row#", "trx row#", "remo# en anilla#", "remo# en trx", "remo# invertido#", "body row#", "australian pull up#"),
        Exercise("Remo al mentón", .other, "upright row#", "remo# al menton"),
        Exercise("BikeErg", .bike, "bikerg#", "bike ergo", "bike ergometer", "bike erg", "bici erg", "c2 bike", "bicicleta erg", "bicierg"),
        Exercise("Remo", .row, "row erg", "rowing machine", "rowing", "rower", "row#", "concept 2", "remo ergometro", "remoergometro", "remo erg", "remo#", "remar", "c2 row#", "c2 rower", "row machine", "indoor row#", "maquina de remo", "remadora", "c2"),
        Exercise("Assault bike", .bike, "assault air bike", "assault bike", "asalt bike", "assalt bike", "assoult bike", "bici assault", "bici de aire", "bicicleta de aire", "air bike", "fan bike", "ass bike", "assault", "air assault", "ab", "rogue bike"),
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
        Exercise("Burpees a barra", .other, "burpee# pull up#", "burpee# to bar", "burpee# a barra", "burpee# con dominada"),
        Exercise("Burpees", .other, "burpee#", "burpe#", "burpi#", "burpy#"),
        // Gimnásticos
        Exercise("Chest to bar", .other, "chest to bar pull up#", "chest to bar", "c2b", "ctb", "pecho a barra"),
        Exercise("Toes to bar", .other, "toe# to bar", "t2b", "ttb", "pies a barra", "pies a la barra", "puntas a barra", "toe# to ring#", "t2r", "ttr", "puntas a la barra"),
        Exercise("Knees to elbows", .other, "knee# to elbow#", "k2e", "kte", "rodillas a codos", "rodilla# a codo#"),
        Exercise("Elevaciones de piernas", .other, "leg raise#", "elevacion# de pierna#"),
        Exercise("Elevaciones de rodillas", .other, "hanging knee raise#", "knee raise#", "hkr", "rodillas al pecho", "elevacion# de rodillas"),
        Exercise("Bar muscle ups", .other, "bar muscle up#", "bmu#"),
        Exercise("Ring muscle ups", .other, "ring muscle up#", "rmu#"),
        Exercise("Muscle ups", .other, "muscle up#", "mu", "muscleup#"),
        Exercise("Dominadas", .other, "pull up#", "dominada#", "chin up#", "kipping pull up#", "strict pull up#", "assisted pull up#", "weighted pull up#"),
        Exercise("Flexiones", .other, "push up#", "press up#", "flexion", "flexiones", "lagartija#", "flexiones de brazo#", "flexiones de pecho", "fondos de pecho"),
        Exercise("Fondos en anillas", .other, "ring dip#", "fondo# en anilla#"),
        Exercise("Fondos", .other, "dip#", "fondo#"),
        Exercise("Abdominales", .other, "ghd sit up#", "sit up#", "abmat sit up#", "abmat#", "abdominal", "abdominales", "abs", "butterfly sit up#", "encogimiento#", "crunch", "crunches"),
        Exercise("Jack knives", .other, "jack knives", "jack knife", "navaja#"),
        Exercise("V-ups", .other, "v up#"),
        Exercise("Plancha", .other, "plank#", "plancha#"),
        Exercise("Hollow", .other, "hollow rock#", "hollow hold#", "hollow", "hollow body rock#", "hollow body hold#", "hollow body"),
        Exercise("Escaladores", .other, "mountain climber#", "escalador", "escaladores"),
        Exercise("Subida a la cuerda", .other, "rope climb#", "subida# de cuerda", "subida# a la cuerda", "trepa# de cuerda", "trepa#"),
        Exercise("Wall walks", .other, "wall walk#"),
        Exercise("Pistols", .other, "pistol squat#", "pistol#", "sentadilla# a una pierna"),
        // Comba y saltos
        Exercise("Double unders", .other, "double under#", "du", "dus", "salto# doble#", "doble# de comba", "dobles comba", "comba doble"),
        Exercise("Comba", .other, "single under#", "comba", "jump rope", "saltos de comba", "saltos simples", "su", "skipping rope", "saltar a la comba", "saltos a la comba"),
        Exercise("Box jump overs", .other, "box jump over#", "bjo#"),
        Exercise("Salto al cajón", .other, "box jump#", "bxj", "salto# al cajon", "salto# a cajon", "salto# cajon"),
        Exercise("Subidas al cajón", .other, "box step up#", "step up#", "step over#", "subida# al cajon", "subida# a cajon", "box step over#", "subida# a banco", "subida# al banco"),
        Exercise("Jumping jacks", .other, "jumping jack#"),
        // Pesas
        Exercise("KB swings", .other, "american kettlebell swing#", "russian kettlebell swing#", "kettlebell swing#", "kettle bell swing#", "american swing#", "russian swing#", "kb swing#", "kbs", "akbs", "rkbs", "swing#", "balanceo# con kettlebell", "balanceo# kettlebell", "balanceo# de kettlebell", "balanceo# ruso#", "balanceo# con pesa rusa"),
        Exercise("Thrusters", .other, "thruster#", "truster#", "thuster#", "squat and press", "dumbbell squat and press"),
        Exercise("Devil press", .other, "devil# press", "devil#", "devil's press"),
        Exercise("Man makers", .other, "man maker#"),
        Exercise("Clean and jerk", .other, "clean and jerk#", "clean & jerk#", "clean n jerk", "c&j", "cnj", "dos tiempos"),
        Exercise("Split jerk", .other, "split jerk#", "tijera olimpica"),
        Exercise("Push jerk", .other, "push jerk#", "pj", "jerk#", "envion"),
        Exercise("Cluster", .other, "cluster#"),
        Exercise("Hang power clean", .other, "hang power clean#", "hpc"),
        Exercise("Power clean", .other, "power clean#", "cargada# de potencia", "pc"),
        Exercise("Clean", .other, "clean#", "cargada#", "cln"),
        Exercise("Power snatch", .other, "power snatch#", "arrancada# de potencia", "psn"),
        Exercise("Snatch", .other, "snatch#", "snatches", "arrancada#", "sn"),
        Exercise("Sumo deadlift high pull", .other, "sumo deadlift high pull#", "sdhp"),
        Exercise("High pull", .other, "high pull#", "tiron# alto#"),
        Exercise("Peso muerto sumo", .other, "sumo deadlift#", "peso muerto sumo", "pesos muertos sumo"),
        Exercise("Peso muerto con trap bar", .other, "trap bar deadlift#", "hex bar deadlift#", "peso muerto con trap bar", "peso muerto barra hexagonal"),
        Exercise("Peso muerto a una pierna", .other, "single leg deadlift#", "single leg rdl#", "sl rdl", "peso muerto a una pierna", "peso muerto unilateral"),
        Exercise("Peso muerto con piernas rígidas", .other, "stiff leg deadlift#", "stiff legged deadlift#", "peso muerto con piernas rigidas"),
        Exercise("Peso muerto rumano", .other, "romanian deadlift#", "rdl#", "peso muerto rumano", "kb romanian deadlift#", "rdl# con mancuernas"),
        Exercise("Peso muerto", .other, "deadlift#", "dead lift#", "dl", "peso muerto", "pesos muertos"),
        Exercise("Sentadilla frontal", .other, "front squat#", "sentadilla# frontal#", "front rack squat#", "fs"),
        Exercise("Sentadilla trasera", .other, "back squat#", "sentadilla# trasera#", "bs"),
        Exercise("Overhead squat", .other, "overhead squat#", "ohs", "sentadilla# overhead"),
        Exercise("Goblet squat", .other, "goblet squat#", "goblet#", "sentadilla# goblet"),
        Exercise("Sentadillas con salto", .other, "jump squat#", "squat jump#", "jumping squat#", "sentadilla# con salto", "sentadilla# saltando", "salto# en sentadilla"),
        Exercise("Sentadillas con saco", .other, "sandbag squat#", "sentadilla# con saco#"),
        Exercise("Sentadilla isométrica", .other, "wall sit#", "silla en pared", "sentadilla isometrica"),
        Exercise("Sentadillas", .other, "air squat#", "squat#", "sentadilla# al aire", "sentadilla# libre#", "sentadilla#"),
        Exercise("Push press", .other, "push press", "pp"),
        Exercise("Press de hombro", .other, "shoulder to overhead", "s2oh", "sto", "strict press", "shoulder press", "overhead press", "ohp", "press militar", "press de hombro#", "press hombro#", "military press", "hombro press"),
        Exercise("Press de banca", .other, "bench press", "press de banca", "press banca", "banca", "bp", "db bench press"),
        Exercise("Turkish get up", .other, "turkish get up#", "tgu", "levantamiento turco"),
        Exercise("Overhead carry", .other, "overhead carry", "overhead walk", "paseo# overhead"),
        Exercise("Sandbag carry", .other, "sandbag carry", "paseo# con saco", "sandbag over shoulder", "carga de saco"),
        Exercise("Hip thrust", .other, "hip thrust#", "puente# de gluteo#", "glute bridge#", "elevacion# de cadera"),
        Exercise("Curl de bíceps", .other, "bicep# curl#", "curl# de biceps", "curl# biceps", "curl#"),
        Exercise("Suitcase carry", .other, "suitcase carry", "suitcase walk", "paseo# maleta"),
        Exercise("Front rack carry", .other, "front rack carry", "front carry"),
        Exercise("Bear crawl", .other, "bear crawl#", "bear walk#", "paso# de oso", "marcha del oso", "andar del oso"),
        Exercise("Dead hang", .other, "dead hang#", "colgado#", "suspension en barra"),
        Exercise("Ball slams", .other, "ball slam#", "slam ball#", "med ball slam#", "slam#"),
        Exercise("Cuerdas de batalla", .other, "battle rope#", "cuerda# de batalla", "ondas de cuerda"),
        Exercise("Tire flips", .other, "tire flip#", "volteo# de rueda"),
        Exercise("Sandbag to shoulder", .other, "sandbag to shoulder", "saco# al hombro"),
        Exercise("Russian twists", .other, "russian twist#", "giro# ruso#"),
        Exercise("Superman", .other, "superman#", "supermans"),
        Exercise("Dead bug", .other, "dead bug#"),
        Exercise("Good mornings", .other, "good morning#", "buenos dias"),
        Exercise("Face pulls", .other, "face pull#"),
        Exercise("Inchworms", .other, "inch worm#"),
        Exercise("Skipping", .other, "skipping", "high knee#", "rodillas arriba"),
        Exercise("Saltos de longitud", .other, "broad jump#", "salto# de longitud", "salto# horizontal#", "salto# largo#"),
        Exercise("Elevaciones de gemelos", .other, "calf raise#", "elevacion# de talon#", "gemelo#")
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
        let forms = Set(exercise.forms + [fold(exercise.name)]).sorted { ($0.count, $0) > ($1.count, $1) }.map { form in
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

    /// Material y sus abreviaturas. Se escribe siempre igual, venga como venga: "DB clean" es "Clean con mancuernas".
    static let equipment: [(forms: String, name: String)] = [
        (#"db|dbs|d\.b\.|dumb\s?bells?|mancuernas?"#, "con mancuernas"),
        (#"kb|kbs|k\.b\.|kettle\s?bells?|pesas? rusas?|rusas?"#, "con kettlebell"),
        (#"bb|barbells?|barra(?: olimpica)?"#, "con barra"),
        (#"sb|sand\s?bags?|sacos?(?: de arena)?"#, "con saco"),
        (#"mb|med\s?balls?|medicine balls?"#, "con medball"),
        (#"plates?|discos?"#, "con disco"),
        (#"bands?|gomas?|bandas?(?: elasticas?)?"#, "con goma"),
        (#"weight(?:ed)? vest|vest|wv|chaleco(?: lastrado)?"#, "con chaleco")
    ]

    /// Unifica el material en lo que acompaña al nombre del ejercicio, en minúsculas y sin tildes.
    static func unifyEquipment(_ detail: String) -> String {
        var result = detail
        for item in equipment {
            result = result.replacingOccurrences(
                of: #"(?<![a-z])(?:con |with |w/\s*)?(?:(?:una?|dos|two|doble|double|dual|single|[12]) )?(?:"# + item.forms + ")(?![a-z])",
                with: item.name, options: .regularExpression)
        }
        return result
    }

    /// "thrusters con KBs" lleva kettlebells; "KBS" a secas son swings.
    static func spellOutKettlebells(_ text: String) -> String {
        text.replacingOccurrences(of: #"\b(con|with)\s+((?:una?|dos|two|[12])\s+)?kbs\b"#, with: "$1 $2kettlebells",
                                  options: [.regularExpression, .caseInsensitive])
    }

    /// Nombre unificado de un texto que ya es solo el nombre, como el que devuelve la IA.
    static func canonical(_ name: String) -> (name: String, kind: StationKind) {
        let parts = split(name)
        guard let exercise = parts.exercise else { return (name, .other) }
        return (parts.detail.isEmpty ? exercise.name : "\(exercise.name) \(parts.detail)", exercise.kind)
    }

    /// Nombre con el que se guarda y se busca un peso por defecto. No distingue "alternos", "a una mano"
    /// ni "con barra", que no cambian de ejercicio.
    static func weightKey(_ name: String) -> String {
        let parts = split(name)
        guard let exercise = parts.exercise else {
            let text = fold(name).split(separator: " ").joined(separator: " ")
            return text.prefix(1).uppercased() + text.dropFirst()
        }
        let detail = parts.detail
            .replacingOccurrences(of: #"\b(?:altern[oa]s?|alternating|alternand?o|single arm|one arm|a una mano|a un brazo|unilateral(?:es)?|con barra)\b"#,
                                  with: " ", options: .regularExpression)
            .split(separator: " ").joined(separator: " ")
        return detail.isEmpty ? exercise.name : "\(exercise.name) \(detail)"
    }

    private static func split(_ name: String) -> (exercise: Exercise?, detail: String) {
        let text = spellOutKettlebells(fold(name)).trimmingCharacters(in: .whitespacesAndNewlines)
        // Un nombre de la propia lista, solo o con su material, se queda como está.
        for exercise in exercises {
            let own = fold(exercise.name)
            if text == own { return (exercise, "") }
            if let item = equipment.first(where: { text == "\(own) \($0.name)" }) { return (exercise, item.name) }
        }
        if let found = find(in: text) {
            let rest = (text[..<found.range.lowerBound] + " " + text[found.range.upperBound...])
                .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
            return (found.exercise, unifyEquipment(rest))
        }
        return (closest(to: text), "")
    }

    /// Ejercicios que casan con una búsqueda, por cualquiera de sus formas y en cualquier idioma:
    /// "box jump" y "salto cajón" dan lo mismo. Los que empiezan por lo escrito, primero.
    static func search(_ query: String, in list: [Exercise]) -> [Exercise] {
        let text = unifyEquipmentAway(spellOutKettlebells(fold(query)))
        let words = text.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        guard !words.isEmpty else { return list }
        let joined = words.joined()
        var starts: [Exercise] = [], others: [Exercise] = []
        for exercise in list {
            let names = [fold(exercise.name)] + exercise.forms.flatMap { [$0.replacingOccurrences(of: "#", with: ""), $0.replacingOccurrences(of: "#", with: "s")] }
            if names.contains(where: { $0.hasPrefix(text) || compact($0).hasPrefix(joined) }) {
                starts.append(exercise)
            } else if names.contains(where: { name in words.allSatisfy { name.contains($0) } || joined.count > 2 && compact(name).contains(joined) }) {
                others.append(exercise)
            }
        }
        // Lo que entendería la app al leerlo en un entreno va el primero.
        let known = find(in: text)?.exercise.name ?? (starts.isEmpty && others.isEmpty ? closest(to: text)?.name : nil)
        let all = starts + others
        guard let first = list.first(where: { $0.name == known }) else { return all }
        return [first] + all.filter { $0.name != first.name }
    }

    /// "db clean" busca "clean"; si solo hay material, se busca tal cual.
    private static func unifyEquipmentAway(_ text: String) -> String {
        var rest = unifyEquipment(text)
        for item in equipment { rest = rest.replacingOccurrences(of: item.name, with: " ") }
        rest = rest.split(separator: " ").joined(separator: " ")
        return rest.isEmpty || find(in: text).map({ find(in: rest)?.exercise.name != $0.exercise.name }) == true ? text : rest
    }

    private static func compact(_ text: String) -> String { text.filter { $0.isLetter || $0.isNumber } }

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
