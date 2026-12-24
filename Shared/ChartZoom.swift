import Foundation

/// Parte de la gráfica que se está viendo, en minutos desde el inicio.
struct ChartZoom: Equatable, Sendable {
    let total: Double
    private(set) var start: Double = 0
    private(set) var length: Double

    /// Medio minuto a lo ancho: con menos, apenas hay medidas de pulso.
    private var minimum: Double { min(0.5, total) }

    init(total: Double) {
        self.total = max(total, 0.1)
        length = self.total
    }

    var isZoomed: Bool { length < total * 0.995 }
    var canZoomIn: Bool { length > minimum * 1.005 }

    /// Más de 1 acerca. `anchor`, de 0 a 1, es el punto de lo visible que no se mueve.
    mutating func scale(by factor: Double, from base: ChartZoom? = nil, anchor: Double = 0.5) {
        guard factor > 0, factor.isFinite else { return }
        let base = base ?? self
        let point = min(max(anchor, 0), 1)
        let fixed = base.start + base.length * point
        length = min(max(base.length / factor, minimum), total)
        move(to: fixed - length * point)
    }

    mutating func move(to newStart: Double) { start = min(max(newStart, 0), total - length) }

    mutating func reset() { self = ChartZoom(total: total) }

    /// Encuadra un tramo con algo de contexto a los lados.
    mutating func fit(_ range: ClosedRange<Double>) {
        let span = range.upperBound - range.lowerBound
        length = min(max(span * 2, 2, minimum), total)
        move(to: (range.lowerBound + range.upperBound - length) / 2)
    }

    /// Mueve lo justo para que el tramo se vea, sin cambiar el zoom salvo que no quepa.
    mutating func reveal(_ range: ClosedRange<Double>) {
        if range.lowerBound >= start, range.upperBound <= start + length { return }
        if range.upperBound - range.lowerBound > length { fit(range) } else { move(to: (range.lowerBound + range.upperBound - length) / 2) }
    }
}

extension SessionResult {
    /// Estación en un minuto de la gráfica. Los tramos cortos son difíciles de acertar: vale la más cercana dentro
    /// de `tolerance`. Si se vuelve a tocar la elegida, pasa a otra que ocupe el mismo tiempo o, si no hay, a ninguna.
    func step(atMinute minute: Double, tolerance: Double, selected: UUID?) -> UUID? {
        let date = start.addingTimeInterval(minute * 60)
        let distances = steps.map { step in
            (id: step.id, distance: max(step.start.timeIntervalSince(date), date.timeIntervalSince(step.end), 0) / 60)
        }
        guard let nearest = distances.map(\.distance).min(), nearest <= tolerance else { return nil }
        let candidates = distances.filter { $0.distance == nearest }.map(\.id)
        guard let i = candidates.firstIndex(where: { $0 == selected }) else { return candidates.first }
        return i + 1 < candidates.count ? candidates[i + 1] : nil
    }
}
