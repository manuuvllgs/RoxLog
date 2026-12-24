import Foundation

/// Convierte texto ("3 rondas / 1000 m run / 50 wall balls 9 kg") en un entreno.
/// Se usa al pegar texto y como alternativa cuando la IA del iPhone no está disponible.
enum TextParser {
    private static let time = #"(?:\d+\s*'\s*\d{1,2}\s*"?|\d+:\d{2}|\d+\s*(?:minutos?|minutes?|mins?|')|\d+\s*(?:segundos?|seconds?|segs?|secs?|s\b|"))"#

    /// Todas las formas de decir "descanso" delante de un tiempo.
    private static let restWord = #"(?:descansos?|descansad?|descansar|desc\.?|des\.|rest(?:ing)?|resting time|reposo|pausas?|paradas?|respiro|recuperacion(?:es)?|recuperar?|recovery|recover|rec(?:up)?\.?|break|breather|off|r\.?)"#
    /// Cómo se descansa; no cambia nada en la app.
    private static let restStyle = #"\b(?:de\s+|of\s+|en\s+|a\s+)?(?:trote|trotando|jog(?:ging)?|caminando|andando|caminar|walk(?:ing)?|paseando|activ[oa]|active|pasiv[oa]|complet[oa]|full|easy|suaves?|total|walk\s*/\s*jog)\b"#
    private static let between = #"\(?\b(?:entre|between|after|tras|despues de)\s+(?:cada\s+|each\s+|every\s+|las\s+)?(?:rondas?|series?|rounds?|sets?|vueltas?|bloques?|blocks?|ejercicios?|exercises?|estacion(?:es)?|stations?|tiradas?|repeticiones|reps|intervalos?|intervals?|runs?|carreras?)\b\)?"#

    static func parse(_ text: String) -> Workout {
        var title: String?
        var blocks: [Block] = []
        var open = false   // el último bloque admite más estaciones
        var scheme: [Int]?   // "21-15-9" en curso
        var schemes: [UUID: [Int]] = [:]
        var pendingRest: [UUID: Int] = [:]   // "3 rondas, descanso 2'" antes de los ejercicios
        var defaultRounds: Set<UUID> = []   // Tabata sin número de series

        func newBlock(name: String = "", rounds: Int = 1) {
            // Un título seguido de "3 rondas" es un solo bloque.
            if open, let last = blocks.last, last.stations.isEmpty {
                if !name.isEmpty { blocks[blocks.count - 1].name = name }
                if rounds > 1 { blocks[blocks.count - 1].rounds = rounds }
            } else {
                blocks.append(Block(name: name, rounds: rounds))
            }
            open = true
            scheme = nil
        }

        for rawLine in text.components(separatedBy: .newlines) {
            let original = rawLine.trimmingCharacters(in: .whitespaces)
            var line = normalize(original)
            guard !line.isEmpty else { continue }
            take(#"^(?:[-•*·>]+|\d{1,2}\s*[.)](?=\s)|[a-z]\d?[.)](?=\s))\s*"#, from: &line)

            // "Min 1: ...", "Minuto 2 - ..." de un EMOM alterno.
            var namesAreStations = scheme != nil || blocks.last?.format.isClocked == true
            if take(#"^min(?:ut[oe])?s?\s*\d+(?:\s*[-y,&]\s*\d+)*\s*[:.)\-]?\s*"#, from: &line) != nil { namesAreStations = true }

            // Time cap: "TC 20'", "time cap: 15 min", "(cap 12)"
            var cap: Int?
            if let g = take(#"\(?\b(?:time\s*cap|tc|t\.c\.|cap|tope|limite|time\s*limit|tiempo\s+(?:limite|maximo|tope))\s*[:=]?\s*(?:(?:de|at|a|of)\s+)?("# + clock + #"|\d+)\)?"#, from: &line)
                ?? take("(" + clock + #")\s*(?:de\s+)?(?:time\s*)?cap\b"#, from: &line) {
                cap = minutes(g[1])
            }

            // Cabeceras de AMRAP, EMOM, Tabata e intervalos. Lo que sobre en la línea puede ser un ejercicio.
            if let header = header(from: &line) {
                newBlock()
                let i = blocks.count - 1
                blocks[i].format = header.format
                blocks[i].rounds = header.rounds ?? 1
                blocks[i].limitSeconds = header.limit
                blocks[i].workSeconds = header.work
                blocks[i].pauseSeconds = header.pause
                if header.format == .intervals && header.rounds == nil { defaultRounds.insert(blocks[i].id) }
                namesAreStations = header.format != .amrap
                take(#"^\s*(?:de|con|of|:|-)\s*"#, from: &line)
                if tidy(line).isEmpty { continue }
            }

            // "21-15-9": las mismas estaciones con esas repeticiones en cada ronda.
            // Dos números que suben, "8-10 reps", son un margen y no un esquema.
            var copy = line
            if let g = take(#"^(\d+(?:\s*-\s*\d+){1,9})(?:\s*(?:reps?|repeticiones))?\b(?!\s*(?:m|km|kg)\b)\s*(?:for time|de|of)?\s*:?"#, from: &copy),
               case let numbers = (g[1] ?? "").split(separator: "-").compactMap({ Int($0.trimmingCharacters(in: .whitespaces)) }),
               numbers.count > 2 || (numbers.first ?? 0) > (numbers.last ?? 0) {
                line = copy
                newBlock()
                scheme = numbers
                schemes[blocks[blocks.count - 1].id] = scheme
                namesAreStations = true
            }

            take(#"^(?:for time|por tiempo|ft)\b\s*:?"#, from: &line)
            if let cap {
                if !open { if let last = blocks.indices.last { blocks[last].limitSeconds = cap } else { newBlock() } }
                if open { blocks[blocks.count - 1].limitSeconds = cap }
            }
            if tidy(line).isEmpty { continue }

            // "Buy-in: 1000 m run", "Calentamiento", "Finisher": bloque aparte con su nombre.
            if let g = take(#"^(buy\s*-?\s*in|buy\s*-?\s*out|cash\s*-?\s*out|cash\s*-?\s*in|finisher|warm\s*-?\s*up|wu|w\.u\.|calentamiento|cool\s*-?\s*down|vuelta a la calma|enfriamiento|(?:part[e]?|bloque|block)\s+(?:[a-e]|\d))\b\s*[:.\-]?\s*"#, from: &line), let name = g[1] {
                newBlock(name: capitalized(name))
                if tidy(line).isEmpty { continue }
            }

            // Descanso, antes que nada, para no confundirlo con el objetivo de la estación.
            var rests: [Int] = []
            let range = #"(?:\s*(?:-|a|to|o)\s*\d+)?\s*"#   // "60-90 s": vale el primero
            let restTime = #"(\d+)"# + range + #"(min(?:utos?|utes?|s)?\b|'(?!\s*\d)|segundos?|seconds?|segs?|secs?|s\b|")"#
            while let g = take(#"(?<![a-z])"# + restWord + #"\s*[:=\-]?\s*(?:(?:de|of|for|durante|aprox\.?)\s+)?(?:("# + time + ")|" + restTime + ")", from: &line)
                    ?? take("(?:(" + time + ")|" + restTime + #")\s*(?:(?:de|of)\s+)?(?<![a-z])"# + restWord + "(?![a-z])", from: &line) {
                if let value = seconds(g[1]) ?? seconds((g[2] ?? "") + (g[3] ?? "")) { rests.append(value) }
            }
            // "90 s caminando", "3 min easy jog": recuperación activa si es corta.
            let slow = #"(?:easy\s+|suave\s+)?(?:walk\s*/\s*jog|caminando|andando|walk(?:ing)?|trotando|trote suave|(?<=easy )jog|jog easy)\b"#
            if rests.isEmpty {
                var copy = line
                if let g = take("(" + time + #")\s*(?:de\s+)?"# + slow, from: &copy) ?? take(#"\b"# + slow + #"\s*:?\s*("# + time + ")", from: &copy),
                   let value = seconds(g[1]), value <= 180 {
                    line = copy
                    rests = [value]
                }
            }
            let rest = rests.first
            if rest != nil {
                take(between, from: &line)
                while take(restStyle, from: &line) != nil {}
                take(#"^\s*(?:de|of|y|and)\s*$"#, from: &line)
            }
            // "Rest" sin tiempo: en un EMOM es un minuto libre; en el resto no aporta nada.
            if rest == nil, matches(#"^\W*(?:no\s+|sin\s+)?"# + restWord + #"(?:\s+(?:only\s+)?(?:as needed|when needed|lo necesario|lo que sobre|lo que te sobre|entre.*|between.*|complet[oa]|total|suficiente|amplia|libre))?\W*$"#, line) {
                if blocks.last?.format == .emom, !blocks[blocks.count - 1].stations.isEmpty {
                    blocks[blocks.count - 1].stations.append(Station(name: "Descanso"))
                }
                continue
            }

            // "Repite 3 veces" al final se aplica a lo que ya hay escrito.
            if let g = take(#"\b(?:repeat|repite|repetir|repetid)\s*:?\s*(?:x\s*)?(\d+)\s*(?:times?|veces|rondas?|rounds?|x)?\b"#, from: &line) {
                let count = Int(g[1] ?? "") ?? 1
                if open, let last = blocks.last, !last.stations.isEmpty, last.format == .rounds {
                    blocks[blocks.count - 1].rounds = count
                    if let rest { blocks[blocks.count - 1].stations[last.stations.count - 1].restSeconds = rest }
                    open = false
                    continue
                }
                newBlock(rounds: count)
            }

            // "3 rondas", "4 rounds for time", "x3"
            if let g = take(#"\b(\d+)\s*(?:rondas?|rounds?|vueltas?|circuitos?|circuits?|rft|rtf|rnds?|rds?|r\.?f\.?t\.?|series|sets|tandas?|times through)\b(?:\s*(?:for time|por tiempo|a tiempo|de|of)\b)?\s*:?"#, from: &line)
                ?? take(#"^x\s*(\d+)$"#, from: &line) ?? take(#"^(\d+)\s*x\s*:?$"#, from: &line) {
                newBlock(rounds: Int(g[1] ?? "") ?? 1)
            }

            // "WB 3x15" -> "3x15 WB", "Sled push 4 x 30 m" -> "4x30 m sled push"
            if let g = take(#"^(.*[a-z].*?)\s*:?\s\b(\d{1,2})\s*x\s*(\d{1,4}(?:[.,]\d+)?(?:\s*-\s*\d+)?(?!\d)(?:\s*(?:km|mts?|metros|m|cals?|calorias|reps?|repeticiones|s|seg|segundos|sec|min|'|")(?![a-z]))?)(?!\s*(?:kg|k\b|lb|/|[.,]?\d))"#, from: &line) {
                line = "\(g[2] ?? "1")x\(g[3] ?? "") \(g[1] ?? "") \(line)"
            }

            // "2x8x400 R45\" R3'": dos bloques de 8 series.
            var groups = 1
            if let g = take(#"^(\d)\s*x\s*(?=\d{1,2}\s*x\s*\d)"#, from: &line) { groups = Int(g[1] ?? "") ?? 1 }

            // "8x200m": una serie es su propio bloque.
            var series: Int?
            if let g = take(#"^(\d{1,2})\s*x\s*(?=\(?\s*\d)(?!\s*\d+(?:[.,]\d+)?\s*kg)"#, from: &line) {
                series = Int(g[1] ?? "")
            }

            var stations: [Station] = []
            // "10 wb y 10 push ups alternando"
            let alternates = take(#"\(?\b(?:alternando(?:los)?|alternos?|alternados?|alternating|alt)\b\.?\)?"#, from: &line) != nil
            if namesAreStations {
                line = line.replacingOccurrences(of: #"\s(?:y|and|&)\s+(?=\d)"#, with: ", ", options: .regularExpression)
            }
            let separators = namesAreStations ? CharacterSet(charactersIn: "+,") : CharacterSet(charactersIn: "+")
            for part in line.components(separatedBy: separators) {
                if let s = station(from: part, isSeries: series != nil, isNamed: namesAreStations && rest == nil) {
                    stations.append(s)
                }
            }
            // "200m run + 10 burpees" en un EMOM: los dos en el mismo intervalo.
            if stations.count > 1, line.contains("+"), !alternates, blocks.last?.format == .emom {
                blocks[blocks.count - 1].allInEachInterval = true
            }

            if stations.isEmpty {
                if let rest {
                    // Línea solo de descanso: pertenece a la estación anterior.
                    if open, let last = blocks.last, last.stations.isEmpty {
                        pendingRest[last.id] = rest
                    } else if let b = blocks.indices.last, let s = blocks[b].stations.indices.last {
                        // En AMRAP, EMOM y Tabata el descanso es al acabar el bloque.
                        if blocks[b].format == .rounds {
                            blocks[b].stations[s].restSeconds = rest
                        } else {
                            blocks[b].restAfterSeconds = rest
                            open = false
                        }
                    }
                } else if tidy(line).count > 1 {
                    if title == nil && blocks.isEmpty { title = original } else { newBlock(name: original) }
                }
                continue
            }
            if let rest {
                if blocks.last?.format ?? .rounds == .rounds { stations[stations.count - 1].restSeconds = rest }
                else { blocks[blocks.count - 1].restAfterSeconds = rest }
            }

            if let series {
                newBlock(rounds: series)
                blocks[blocks.count - 1].stations = stations
                if groups > 1 {
                    blocks[blocks.count - 1].restAfterSeconds = rests.count > 1 ? rests[1] : rest
                    let model = blocks[blocks.count - 1]
                    for _ in 1..<groups {
                        var copy = model
                        copy.id = UUID()
                        for i in copy.stations.indices { copy.stations[i].id = UUID() }
                        blocks.append(copy)
                    }
                    blocks[blocks.count - 1].restAfterSeconds = nil
                }
                open = false
            } else {
                if !open { newBlock() }
                blocks[blocks.count - 1].stations += stations
            }
        }

        for i in blocks.indices {
            if let rest = pendingRest[blocks[i].id], let last = blocks[i].stations.indices.last {
                if blocks[i].format == .rounds { blocks[i].stations[last].restSeconds = blocks[i].stations[last].restSeconds ?? rest }
                else { blocks[i].restAfterSeconds = rest }
            }
            if let reps = schemes[blocks[i].id] {
                blocks[i].stations = reps.flatMap { n in
                    blocks[i].stations.map { station in
                        var station = station
                        station.id = UUID()
                        if station.distanceMeters == nil && station.calories == nil && station.reps == nil { station.reps = n }
                        return station
                    }
                }
            }
            // Un Tabata clásico son 8 series en total.
            if defaultRounds.contains(blocks[i].id) {
                let count = max(1, blocks[i].stations.count)
                blocks[i].rounds = max(1, (8 + count - 1) / count)
            }
        }
        blocks.removeAll { $0.stations.isEmpty }
        return Workout(name: title ?? "Entreno", blocks: blocks)
    }

    // MARK: Cabeceras de formato

    /// Duración en una cabecera: "12:00", "12 min", "12'", "90 s".
    private static let clock = #"(?:\d+:\d{2}|\d+\s*(?:minutos?|minutes?|mins?|'|m\b)|\d+\s*(?:segundos?|seconds?|segs?|secs?|s\b|"))"#

    private struct Header {
        var format: BlockFormat
        var limit: Int?
        var work: Int?
        var pause: Int?
        var rounds: Int?
    }

    private static func header(from line: inout String) -> Header? {
        let duration = "(" + clock + #"|\d+(?!\s*(?:x|reps?|rondas?|rounds?|cals?|kg|km|\d)))"#

        if matches(#"\bamrap\b"#, line) {
            let g = take(#"\bamrap\b\s*[:\-]?\s*(?:de|in|en|x)?\s*"# + duration, from: &line)
                ?? take(duration + #"\s*(?:de\s+)?\bamrap\b"#, from: &line)
            if g == nil { take(#"\bamrap\b"#, from: &line) }
            return Header(format: .amrap, limit: minutes(g?[1]) ?? 600)
        }

        // EMOM, E2MOM, "cada 2 min", "every 1:30"
        var every: Int?
        if let g = take(#"\be(\d{1,2})mom\b"#, from: &line) {
            every = (Int(g[1] ?? "") ?? 1) * 60
        } else if take(#"\be\s*mom\b|\bevery minute on the minute\b|\bcada minuto\b"#, from: &line) != nil {
            every = 60
        } else if let g = take(#"\b(?:cada|every)\s+("# + clock + ")", from: &line) {
            every = seconds(g[1])
        }
        if let every, every > 0 {
            var header = Header(format: .emom, work: every)
            if let g = take(#"^\s*[:\-]?\s*x\s*(\d+)\b(?:\s*(?:rondas?|rounds?|series|sets))?"#, from: &line) {
                header.limit = every * (Int(g[1] ?? "") ?? 1)
            } else if let g = take(#"^\s*[:\-]?\s*(?:de|x|durante|for)?\s*"# + duration, from: &line)
                        ?? take("^" + duration + #"\s*(?:de\s*)?$"#, from: &line) {
                header.limit = minutes(g[1])
            } else if let g = take(#"\(?\b(\d+)\s*(?:rondas|rounds|series|sets)\b\)?"#, from: &line) {
                header.limit = every * (Int(g[1] ?? "") ?? 1)
            }
            take(#"\(?\b\d+\s*(?:rondas?|rounds?|series|sets)\b\)?"#, from: &line)
            return Header(format: .emom, limit: header.limit ?? every * 10, work: every)
        }

        // Tabata, "30/30 x 10", "40 s on / 20 s off x 5", "40\" trabajo 20\" descanso"
        let isTabata = take(#"\btabata\b"#, from: &line) != nil
        let length = #"(\d+:\d{2}|\d+)(?!\d)\s*(?:segundos?|seconds?|segs?|secs?|s\b|")?"#
        let pattern = #"\b"# + length + #"\s*(?:on|trabajo|work)?\s*[/\-]?\s*"# + length + #"\s*(?:off|descanso|rest)\b"#
        let slash = #"^"# + length + #"\s*/\s*"# + length + #"(?=\s*(?:$|x\s*\d|:|\())"#
        let g = take(pattern, from: &line) ?? take(slash, from: &line)
        guard isTabata || g != nil else { return nil }
        let rounds = take(#"\bx\s*(\d+)\b|\b(\d+)\s*(?:rondas?|rounds?|series|sets)\b"#, from: &line)
        return Header(format: .intervals, work: seconds(g?[1]) ?? 20, pause: seconds(g?[2]) ?? 10,
                      rounds: rounds.flatMap { Int($0[1] ?? $0[2] ?? "") })
    }

    /// En una cabecera, un número suelto son minutos.
    private static func minutes(_ text: String?) -> Int? {
        guard let text else { return nil }
        if let n = Int(text.trimmingCharacters(in: .whitespaces)) { return n * 60 }
        return matches(#"^\d+\s*m\b"#, text) ? seconds(text).map { $0 * 60 } : seconds(text)
    }

    private static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

    // MARK: Una estación

    /// Ocupa el sitio del ejercicio mientras se leen los números de alrededor.
    private static let mark = "§"

    private static func station(from text: String, isSeries: Bool, isNamed: Bool = false) -> Station? {
        var s = text
        var station = Station()
        var notes: [String] = []

        // El ejercicio, antes que los números: "T2B" y "C2B" llevan cifras.
        var exercise: ExerciseDictionary.Exercise?
        if let found = ExerciseDictionary.find(in: s) {
            exercise = found.exercise
            s.replaceSubrange(found.range, with: " \(mark) ")
        }
        let isDistanceKind = exercise.map { [.run, .row, .skiErg, .bike].contains($0.kind) } ?? true

        if let g = take(#"(?:@|\ba\b)?\s*(\d{1,2}:\d{2})\s*(?:min)?\s*/\s*(km|500\s*m?)"#, from: &s) {
            notes.append("a \(g[1] ?? "") /\(g[2] == "km" ? "km" : "500 m")")
        }
        if take(#"\b(?:por|x|c/|cada)\s*(?:lado|pierna|brazo)\b|/\s*(?:lado|side|pierna|brazo|leg|arm)\b|\b(?:per|each)\s+(?:side|leg|arm)\b"#, from: &s) != nil {
            notes.append("por lado")
        }
        // Indicaciones que no forman parte del nombre.
        if let g = take(#"(?:@|\ba\b|\bal\b|\bat\b|\bcon\b)?\s*\b(ritmo(?: de)? (?:carrera|competicion|hyrox|5k|10k)|race pace|race weight|peso(?: de)? competicion|unbroken|ub|sin soltar|pesad[oa]s?|heavy|ligero|light|suaves?|easy|fuertes?|rapid[oa]s?|fast|alternas?|alternating|alternand?o)\b"#, from: &s), let note = g[1] {
            notes.append(note)
        }
        s = s.replacingOccurrences(of: #"\b(?:steps?|pasos?)\b"#, with: " ", options: .regularExpression)
        // "8-10 reps": vale el primero.
        s = s.replacingOccurrences(of: #"\b(\d+)\s*(?:-|a|to)\s*\d+(?=\s*(?:reps?|repeticiones|§|$))"#, with: "$1", options: .regularExpression)
        var isMax = false
        if take(#"\b(?:max(?:im[oa]s?)?\.?(?:\s*(?:reps?|repeticiones|cals?))?|al\s+(?:fallo|maximo))(?![a-z])"#, from: &s) != nil {
            isMax = true
            notes.append("al máximo")
        }

        // Peso: "9kg", "2x24/16 kg", "20 lb". "24k" es peso salvo en carrera, remo, ski y bici.
        let number = #"(\d+(?:[.,]\d+)?)(?:\s*/\s*\d+(?:[.,]\d+)?)?"#
        let kilo = isDistanceKind ? "" : #"|k\b"#
        if let g = take(#"(?:\b([1-4])\s*x\s*)?"# + number + #"\s*(?:kgs?\b|kilos?\b"# + kilo + ")", from: &s) {
            station.weightKg = decimal(g[2])
            if let count = g[1], let kg = station.weightKg { notes.append("\(count) × \(Format.weight(kg))") }
        } else if let g = take(#"(?:\b([1-4])\s*x\s*)?"# + number + #"\s*(?:lbs?\b|libras?\b|#)"#, from: &s), let pounds = decimal(g[2]) {
            station.weightKg = (pounds * 0.45359 * 2).rounded() / 2
            notes.append((g[1].map { "\($0) × " } ?? "") + "\(Format.number(pounds)) lb")
        }

        // Pares por categoría, "30/24 cal": vale el primero.
        s = s.replacingOccurrences(of: #"(\d+(?:[.,]\d+)?)\s*/\s*\d+(?:[.,]\d+)?"#, with: "$1", options: .regularExpression)

        if let g = take(#"\b(\d{1,3}(?:\.\d{3})+|\d+(?:[.,]\d+)?)\s*(kms?|k|kilometros?|metros?|meters?|mtrs?|mts?|m)\b\.?"#, from: &s) {
            if g[2]?.hasPrefix("k") == true {
                station.distanceMeters = decimal(g[1]).map { $0 * 1000 }
            } else if let raw = g[1] {
                station.distanceMeters = matches(#"^\d{1,3}(?:\.\d{3})+$"#, raw)
                    ? Double(raw.replacingOccurrences(of: ".", with: "")) : decimal(raw)
            }
        }
        if let g = take(#"\b(\d+)\s*(?:kcals?|calorias?|cals?)\b\.?"#, from: &s) { station.calories = Int(g[1] ?? "") }
        if let g = take("(" + time + ")", from: &s) { station.targetSeconds = seconds(g[1]) }

        s = s.replacingOccurrences(of: #"(\d)([a-z])"#, with: "$1 $2", options: .regularExpression)
        if let g = take(#"\bx?\s*(\d+)\s*(?:repeticiones|repes|reps?|rep|uds?|veces)?\b\.?"#, from: &s), let n = Int(g[1] ?? "") {
            // "5x1000" o "remo 500": sin unidad, pero son metros.
            if station.distanceMeters == nil, n >= 100,
               exercise.map({ [.run, .row, .skiErg].contains($0.kind) }) ?? (isSeries && tidy(s).isEmpty) {
                station.distanceMeters = Double(n)
            } else {
                station.reps = n
            }
        }

        // Lo que queda alrededor son matices: "con chaleco", "alternas"...
        let extra = tidy(s.replacingOccurrences(of: mark, with: " "))
        if exercise == nil, let close = ExerciseDictionary.closest(to: extra) {
            exercise = close
            s = mark
        }
        // El material se escribe siempre igual.
        var detail = s == mark ? "" : extra
        if exercise != nil {
            for (pattern, text) in [(#"\b(?:con |with |w/\s*)?(?:db|dbs|dumbbells?|mancuernas?)\b"#, "con mancuernas"),
                                    (#"\b(?:con |with |w/\s*)?(?:kb|kbs|kettlebells?|pesas? rusas?)\b"#, "con kettlebell"),
                                    (#"\b(?:con |with |w/\s*)?(?:bb|barbells?|barra)\b"#, "con barra")] {
                detail = detail.replacingOccurrences(of: pattern, with: text, options: .regularExpression)
            }
        }

        let hasTarget = station.distanceMeters != nil || station.reps != nil || station.calories != nil
            || station.targetSeconds != nil || isMax
        // Sin números, solo vale si el nombre es exacto: "Día de trineo" es un título.
        let isExact = exercise != nil && detail.isEmpty
        guard hasTarget || isExact || (isNamed && (exercise != nil || extra.count > 2)) else { return nil }
        // Un número suelto, sin ejercicio ni unidad, no es una estación.
        if exercise == nil, extra.isEmpty, station.distanceMeters == nil { return nil }

        // Distancia sin nombre = carrera.
        station.kind = exercise?.kind ?? (extra.isEmpty ? .run : .other)
        if let exercise {
            station.name = detail.isEmpty ? exercise.name : "\(exercise.name) \(detail)"
        } else {
            station.name = extra.isEmpty ? StationKind.run.displayName : capitalized(extra)
        }
        station.notes = notes.isEmpty ? nil : notes.joined(separator: " · ")
        return station
    }

    // MARK: Utilidades

    private static func normalize(_ text: String) -> String {
        var s = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES"))
        for (from, to) in [("’", "'"), ("′", "'"), ("´", "'"), ("‘", "'"), ("”", "\""), ("“", "\""), ("″", "\""), ("''", "\""), ("×", "x"), ("–", "-"), ("—", "-")] {
            s = s.replacingOccurrences(of: from, with: to)
        }
        // Ceros y unos mal leídos en una pizarra: "1O wb", "5o burpees", "l0 cal".
        for (pattern, digit) in [(#"(?<=\d)o(?=[\s\do]|m\b|$)"#, "0"), (#"(?<![a-z\d])[l|](?=\d)"#, "1")] {
            s = s.replacingOccurrences(of: pattern, with: digit, options: .regularExpression)
        }
        return s.trimmingCharacters(in: .whitespaces)
    }

    private static func tidy(_ text: String) -> String {
        var s = text
        take(#"^[\s\-–:;,.()@•*]*(?:(?:de|of|a|x)\b)?"#, from: &s)
        s = s.trimmingCharacters(in: CharacterSet(charactersIn: " -–:;,.()[]@•·*/=+"))
        take(#"\s(?:x|de|a|con|of|with)$"#, from: &s)
        if s == "x" { s = "" }
        return s.split(separator: " ").joined(separator: " ")
    }

    private static func decimal(_ text: String?) -> Double? {
        text.flatMap { Double($0.replacingOccurrences(of: ",", with: ".")) }
    }

    static func seconds(_ text: String?) -> Int? {
        guard let text else { return nil }
        let numbers = text.split { !$0.isNumber }.compactMap { Int($0) }
        guard let first = numbers.first else { return nil }
        if numbers.count > 1 { return first * 60 + numbers[1] }
        return text.contains("min") || text.contains("'") ? first * 60 : first
    }

    private static func matches(_ pattern: String, _ text: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    /// Busca el patrón, lo quita del texto y devuelve los grupos.
    @discardableResult
    private static func take(_ pattern: String, from text: inout String) -> [String?]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let whole = Range(match.range, in: text) else { return nil }
        let groups = (0..<match.numberOfRanges).map { i in
            Range(match.range(at: i), in: text).map { String(text[$0]) }
        }
        text.replaceSubrange(whole, with: whole.lowerBound == text.startIndex ? "" : " ")
        return groups
    }
}
