import Foundation

/// Zonas de pulso por porcentaje de la frecuencia máxima.
enum HeartZone: Int, CaseIterable, Identifiable, Sendable {
    case z1 = 1, z2, z3, z4, z5

    /// Con la que se calculan mientras no se ponga la propia en Ajustes.
    static let standardMaximum = 190

    var id: Int { rawValue }
    var name: String { "Z\(rawValue)" }

    /// Parte de la máxima en la que empieza. La Z1 recoge todo lo que hay por debajo del 60 %.
    private var lowerShare: Double {
        switch self {
        case .z1: 0
        case .z2: 0.6
        case .z3: 0.7
        case .z4: 0.8
        case .z5: 0.9
        }
    }

    /// Primeras pulsaciones de la zona.
    func lowerBound(maximum: Int) -> Double { lowerShare * Double(maximum) }

    static func zone(of bpm: Double, maximum: Int) -> HeartZone {
        allCases.last { bpm >= $0.lowerBound(maximum: maximum) } ?? .z1
    }

    /// Trozo de la gráfica dentro de una sola zona.
    struct Segment: Identifiable, Sendable {
        let id: Int
        let zone: HeartZone
        var points: [HeartSample]
    }

    /// Parte el pulso en trozos de un color, cortando justo donde se cruza de una zona a otra.
    static func segments(_ samples: [HeartSample], maximum: Int) -> [Segment] {
        guard let first = samples.first else { return [] }
        var result = [Segment(id: 0, zone: zone(of: first.bpm, maximum: maximum), points: [first])]
        for (a, b) in zip(samples, samples.dropFirst()) {
            let rising = b.bpm > a.bpm
            let crossed = allCases.map { ($0, $0.lowerBound(maximum: maximum)) }
                .filter { rising ? a.bpm < $0.1 && $0.1 <= b.bpm : b.bpm < $0.1 && $0.1 <= a.bpm }
            for (zone, limit) in rising ? crossed : crossed.reversed() {
                let share = (limit - a.bpm) / (b.bpm - a.bpm)
                let cut = HeartSample(date: a.date.addingTimeInterval(b.date.timeIntervalSince(a.date) * share), bpm: limit)
                result[result.count - 1].points.append(cut)
                let next = rising ? zone : HeartZone(rawValue: zone.rawValue - 1) ?? .z1
                result.append(Segment(id: result.count, zone: next, points: [cut]))
            }
            result[result.count - 1].points.append(b)
        }
        return result
    }

    /// Segundos en cada zona. Los huecos de más de un minuto sin medir no cuentan.
    static func durations(_ samples: [HeartSample], maximum: Int) -> [HeartZone: TimeInterval] {
        var result: [HeartZone: TimeInterval] = [:]
        for (a, b) in zip(samples, samples.dropFirst()) where b.date.timeIntervalSince(a.date) <= 60 {
            for segment in segments([a, b], maximum: maximum) {
                guard let start = segment.points.first?.date, let end = segment.points.last?.date else { continue }
                result[segment.zone, default: 0] += end.timeIntervalSince(start)
            }
        }
        return result
    }
}

/// Trozo de la línea de pulso, dentro o fuera de lo que se ha seleccionado.
struct HeartPiece: Sendable {
    let isHighlighted: Bool
    let samples: [HeartSample]

    /// Corta el pulso justo en los bordes de los tramos elegidos. Sin tramos, todo cuenta como destacado.
    static func split(_ samples: [HeartSample], highlighting intervals: [ClosedRange<Date>]) -> [HeartPiece] {
        guard let first = samples.first, let last = samples.last else { return [] }
        guard !intervals.isEmpty else { return [HeartPiece(isHighlighted: true, samples: samples)] }
        let cuts = Set(intervals.flatMap { [$0.lowerBound, $0.upperBound] }).filter { $0 > first.date && $0 < last.date }.sorted()

        var result: [HeartPiece] = []
        var current = [first]
        var pending = cuts[...]
        func close() {
            guard current.count > 1, let start = current.first?.date, let end = current.last?.date else { return }
            let middle = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
            result.append(HeartPiece(isHighlighted: intervals.contains { $0.contains(middle) }, samples: current))
        }
        for sample in samples.dropFirst() {
            while let cut = pending.first, cut <= sample.date, let previous = current.last {
                pending.removeFirst()
                let length = sample.date.timeIntervalSince(previous.date)
                let share = length > 0 ? cut.timeIntervalSince(previous.date) / length : 1
                let edge = HeartSample(date: cut, bpm: previous.bpm + (sample.bpm - previous.bpm) * share)
                if edge != previous { current.append(edge) }
                close()
                current = [edge]
            }
            if sample != current.last { current.append(sample) }
        }
        close()
        return result
    }
}
