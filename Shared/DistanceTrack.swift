import Foundation

/// Metros acumulados que va midiendo el reloj, para saber cuántos corresponden a cada carrera.
struct DistanceTrack: Sendable {
    private var points: [(date: Date, total: Double)] = []
    private let start: Date

    init(start: Date) { self.start = start }

    /// `total` es lo acumulado desde el inicio del entreno hasta `date`.
    mutating func add(total: Double, at date: Date) {
        guard date > points.last?.date ?? start, total >= points.last?.total ?? 0 else { return }
        points.append((date, total))
    }

    /// Metros entre dos momentos; nil si el reloj no ha medido nada todavía.
    func meters(from: Date, to: Date) -> Double? {
        guard !points.isEmpty, to > from else { return nil }
        return max(0, total(at: to) - total(at: from))
    }

    /// Entre dos medidas se reparte por igual. Después de la última no se supone nada.
    private func total(at date: Date) -> Double {
        guard let i = points.firstIndex(where: { $0.date >= date }) else { return points.last?.total ?? 0 }
        let next = points[i], previous = i > 0 ? points[i - 1] : (date: start, total: 0)
        let length = next.date.timeIntervalSince(previous.date)
        guard length > 0 else { return next.total }
        let share = max(0, date.timeIntervalSince(previous.date)) / length
        return previous.total + (next.total - previous.total) * share
    }
}
